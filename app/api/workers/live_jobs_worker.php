<?php

declare(strict_types=1);

require dirname(__DIR__) . '/vendor/autoload.php';

use Dotenv\Dotenv;
use ProfExcellent\Workers\LiveJobsWorker;

$dotenv = Dotenv::createImmutable(dirname(__DIR__));
$dotenv->safeLoad();

$worker = new LiveJobsWorker();
$worker->runLoop();
