<?php

declare(strict_types=1);

namespace ProfExcellent\Controllers;

use ProfExcellent\Core\Request;
use ProfExcellent\Core\Response;

/** Public marketing / legal pages for profexcellent.net */
final class SitePagesController
{
    public function __construct(
        private readonly string $root
    ) {
    }

    public function home(Request $request): void
    {
        Response::html($this->render('home', [
            'title' => 'ProfExcellent — Plateforme éducative',
            'heading' => 'ProfExcellent',
            'intro' => 'Plateforme de gestion pour centres de formation, enseignants, élèves et parents.',
        ]));
    }

    public function privacyPolicy(Request $request): void
    {
        Response::html($this->render('privacy-policy', [
            'title' => 'Politique de confidentialité — ProfExcellent',
            'heading' => 'Politique de confidentialité',
        ]));
    }

    public function deleteAccount(Request $request): void
    {
        Response::html($this->render('delete-account', [
            'title' => 'Suppression de compte — ProfExcellent',
            'heading' => 'Demande de suppression de compte',
        ]));
    }

    /**
     * @param array<string, string> $vars
     */
    private function render(string $page, array $vars): string
    {
        $path = $this->root . '/resources/site/' . $page . '.html';
        if (!is_readable($path)) {
            Response::error('Page not found', 404);
        }
        $html = (string) file_get_contents($path);
        foreach ($vars as $key => $value) {
            $html = str_replace('{{' . $key . '}}', htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8'), $html);
        }

        return $html;
    }
}
