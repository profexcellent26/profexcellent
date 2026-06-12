<?php

declare(strict_types=1);

namespace ProfExcellent\Services;

use DateTimeImmutable;
use Lcobucci\JWT\Configuration;
use Lcobucci\JWT\Signer\Hmac\Sha256;
use Lcobucci\JWT\Signer\Key\InMemory;
use Lcobucci\JWT\Token\RegisteredClaims;
use Lcobucci\JWT\Validation\Constraint\LooseValidAt;
use Lcobucci\JWT\Validation\Constraint\SignedWith;
use ProfExcellent\Core\Response;
use Psr\Clock\ClockInterface;

final class JwtService
{
    private static function configuration(): Configuration
    {
        $secret = $_ENV['JWT_SECRET'] ?? '';
        if (strlen($secret) < 32) {
            Response::error('Server misconfiguration: JWT_SECRET too short', 500);
        }
        return Configuration::forSymmetricSigner(
            new Sha256(),
            InMemory::plainText($secret)
        );
    }

    public static function accessTtl(): int
    {
        return (int) ($_ENV['JWT_ACCESS_TTL'] ?? 900);
    }

    public static function refreshTtl(): int
    {
        return (int) ($_ENV['JWT_REFRESH_TTL'] ?? 604800);
    }

    /**
     * @param array{sub:int, school_id:?int, role:string, email:string} $claims
     */
    public static function issueAccess(array $claims): string
    {
        $config = self::configuration();
        $now = new DateTimeImmutable();
        $issuer = $_ENV['API_BASE_URL'] ?? 'https://app.profexcellent.com';
        $builder = $config->builder()
            ->issuedBy($issuer)
            ->issuedAt($now)
            ->expiresAt($now->modify('+' . self::accessTtl() . ' seconds'))
            ->relatedTo((string) $claims['sub'])
            ->withClaim('type', 'access')
            ->withClaim('school_id', $claims['school_id'])
            ->withClaim('role', $claims['role'])
            ->withClaim('email', $claims['email']);

        $token = $builder->getToken($config->signer(), $config->signingKey());
        return $token->toString();
    }

    public static function decodeAccess(string $jwt): object
    {
        $config = self::configuration();
        $token = $config->parser()->parse($jwt);
        $clock = self::systemClock();
        $config->validator()->assert($token, new SignedWith($config->signer(), $config->verificationKey()));
        $config->validator()->assert($token, new LooseValidAt($clock));

        if ($token->claims()->get('type') !== 'access') {
            throw new \RuntimeException('wrong token type');
        }

        $sub = $token->claims()->get(RegisteredClaims::SUBJECT);
        $schoolId = $token->claims()->get('school_id');
        $role = $token->claims()->get('role');
        $email = $token->claims()->get('email');

        return (object) [
            'sub' => is_numeric($sub) ? (int) $sub : $sub,
            'school_id' => $schoolId !== null && $schoolId !== '' ? (int) $schoolId : null,
            'role' => (string) $role,
            'email' => (string) $email,
            'type' => 'access',
        ];
    }

    public static function randomRefreshToken(): string
    {
        return bin2hex(random_bytes(32));
    }

    public static function hashRefresh(string $plain): string
    {
        return hash('sha256', $plain);
    }

    private static function systemClock(): ClockInterface
    {
        return new class implements ClockInterface {
            public function now(): DateTimeImmutable
            {
                return new DateTimeImmutable();
            }
        };
    }
}
