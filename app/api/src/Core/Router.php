<?php

declare(strict_types=1);

namespace ProfExcellent\Core;

use ProfExcellent\Middleware\RoleMiddleware;
use ProfExcellent\Middleware\RateLimitMiddleware;
use ProfExcellent\Middleware\SuperAdminMiddleware;

final class Router
{
    /** @var list<array{method:string,pattern:string,handler:callable,middleware:list<string>}> */
    private array $routes = [];

    public function get(string $pattern, callable $handler, array $middleware = []): void
    {
        $this->add('GET', $pattern, $handler, $middleware);
    }

    public function post(string $pattern, callable $handler, array $middleware = []): void
    {
        $this->add('POST', $pattern, $handler, $middleware);
    }

    public function put(string $pattern, callable $handler, array $middleware = []): void
    {
        $this->add('PUT', $pattern, $handler, $middleware);
    }

    public function delete(string $pattern, callable $handler, array $middleware = []): void
    {
        $this->add('DELETE', $pattern, $handler, $middleware);
    }

    private function add(string $method, string $pattern, callable $handler, array $middleware): void
    {
        $this->routes[] = [
            'method' => $method,
            'pattern' => $pattern,
            'handler' => $handler,
            'middleware' => $middleware,
        ];
    }

    public function dispatch(Request $request): void
    {
        foreach ($this->routes as $route) {
            if ($route['method'] !== $request->method) {
                continue;
            }
            $params = $this->match($route['pattern'], $request->path);
            if ($params === null) {
                continue;
            }
            $request->routeParams = $params;
            $pipeline = $route['middleware'];
            $handler = $route['handler'];
            foreach ($pipeline as $mw) {
                if ($mw === 'jwt') {
                    JwtMiddleware::handle($request);
                    continue;
                }
                if ($mw === 'super_admin') {
                    SuperAdminMiddleware::handle($request);
                    continue;
                }
                if (str_starts_with($mw, 'rate_limit:')) {
                    $profile = trim(substr($mw, strlen('rate_limit:')));
                    RateLimitMiddleware::handle($request, $profile);
                    continue;
                }
                if (str_starts_with($mw, 'role:')) {
                    $roles = array_values(array_filter(
                        array_map('trim', explode(',', substr($mw, 5))),
                        static fn (string $role): bool => $role !== ''
                    ));
                    RoleMiddleware::handle($request, $roles);
                }
            }
            $handler($request);
            return;
        }
        Response::error('Not found', 404);
    }

    /**
     * @return array<string, string>|null
     */
    private function match(string $pattern, string $path): ?array
    {
        $pattern = rtrim($pattern, '/') ?: '/';
        if ($path !== '/' && str_ends_with($pattern, '/')) {
            $pattern = rtrim($pattern, '/');
        }
        $regex = preg_replace_callback('/\{([a-zA-Z_]+)\}/', static function (array $m): string {
            return '(?P<' . $m[1] . '>[^/]+)';
        }, $pattern);
        $regex = '#^' . $regex . '$#';
        if (!preg_match($regex, $path, $matches)) {
            return null;
        }
        $params = [];
        foreach ($matches as $k => $v) {
            if (is_string($k)) {
                $params[$k] = $v;
            }
        }
        return $params;
    }
}
