<?php
return [
    'stateful' => [],
    'guard' => ['web'],
    'expiration' => (int) env('SANCTUM_TOKEN_EXPIRATION_MINUTES', 43200),
    'token_prefix' => env('SANCTUM_TOKEN_PREFIX', ''),
    'middleware' => ['authenticate_session' => Laravel\Sanctum\Http\Middleware\AuthenticateSession::class],
];
