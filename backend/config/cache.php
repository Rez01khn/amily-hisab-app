<?php
return ['default' => env('CACHE_STORE', 'file'),
 'stores' => ['file' => ['driver' => 'file', 'path' => storage_path('framework/cache/data')],
              'array' => ['driver' => 'array', 'serialize' => false],
              'database' => ['driver' => 'database', 'table' => 'cache']],
 'prefix' => env('CACHE_PREFIX', 'family_hisab_cache')];
