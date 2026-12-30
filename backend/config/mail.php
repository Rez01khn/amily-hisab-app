<?php
return ['default' => env('MAIL_MAILER', 'log'),
 'mailers' => ['log' => ['driver' => 'log', 'channel' => env('MAIL_LOG_CHANNEL')],
   'smtp' => ['driver' => 'smtp', 'host' => env('MAIL_HOST'), 'port' => env('MAIL_PORT', 587), 'username' => env('MAIL_USERNAME'), 'password' => env('MAIL_PASSWORD')]],
 'from' => ['address' => env('MAIL_FROM_ADDRESS', 'hello@example.com'), 'name' => env('MAIL_FROM_NAME', 'Family Hisab')]];
