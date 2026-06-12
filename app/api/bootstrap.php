<?php

declare(strict_types=1);

use Dotenv\Dotenv;

$root = __DIR__;
require $root . '/vendor/autoload.php';

if (is_readable($root . '/.env')) {
    Dotenv::createImmutable($root)->safeLoad();
}
