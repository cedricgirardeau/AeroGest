<?php
require __DIR__ . '/vendor/autoload.php';
$dotenv = Dotenv\Dotenv::createImmutable(__DIR__);
$dotenv->load();
$app = new \AeroGest\Application(__DIR__);
$app->registerProviders();
$app->registerRoutes();
$response = $app->handleRequest();
$response->send();
