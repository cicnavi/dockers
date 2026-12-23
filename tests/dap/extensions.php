<?php

// Checks that the extensions are there and that the ones which depend on a
// library or on each other work: extensions.php VERSION

declare(strict_types=1);

set_error_handler(static function (int $level, string $message): never {
    throw new ErrorException($message);
});

$expected = [
    'apcu', 'bcmath', 'bz2', 'calendar', 'curl', 'dba', 'dl_test', 'dom', 'enchant', 'exif', 'ffi',
    'fileinfo', 'gd', 'gettext', 'gmp', 'igbinary', 'intl', 'ldap', 'mbstring', 'memcached', 'mongodb',
    'mysqli', 'openssl', 'pcntl', 'pcov', 'pdo_mysql', 'pdo_pgsql', 'pdo_sqlite', 'pgsql', 'readline',
    'redis', 'shmop', 'snmp', 'soap', 'sockets', 'sodium', 'sqlite3', 'sysvmsg', 'sysvsem', 'sysvshm',
    'tidy', 'xdebug', 'xsl', 'Zend OPcache', 'zip',
];
if (in_array($argv[1], ['82', '83'], true)) {
    $expected[] = 'pspell';
}

$data = ['a' => 1, 'b' => [true, null, 'x', 1.5], 'c' => new ArrayObject([1])];

$checks = [
    'apcu' => fn() => apcu_store('key', $data) && apcu_fetch('key') == $data,
    'ffi' => fn() => FFI::cdef('int abs(int);')->abs(-3) === 3,
    'gd' => function () {
        $info = gd_info();
        return $info['FreeType Support'] && $info['JPEG Support'] && $info['PNG Support'] && $info['WebP Support'];
    },
    'gmp' => fn() => gmp_strval(gmp_pow(2, 100)) === '1267650600228229401496703205376',
    'igbinary' => fn() => igbinary_unserialize(igbinary_serialize($data)) == $data,
    'intl' => fn() => (new NumberFormatter('hr_HR', NumberFormatter::DECIMAL))->format(1234.5) === '1.234,5',
    'ldap' => fn() => ldap_connect('ldap://localhost') !== false,
    'memcached' => fn() => (new Memcached())->addServer('localhost', 11211),
    'mongodb' => fn() => MongoDB\BSON\Document::fromPHP(['a' => 1])->get('a') === 1,
    'pdo' => fn() => array_diff(['mysql', 'pgsql', 'sqlite'], PDO::getAvailableDrivers()) === [],
    'pdo_sqlite' => fn() => (new PDO('sqlite::memory:'))->query('select 1 + 1')->fetchColumn() == 2,
    'redis' => fn() => (new Redis())->isConnected() === false,
    'sodium' => fn() => strlen(sodium_crypto_secretbox_keygen()) === SODIUM_CRYPTO_SECRETBOX_KEYBYTES,
    'timezone' => fn() => trim((string) shell_exec('date +%Z')) !== 'UTC',
    'xsl' => fn() => (new XSLTProcessor())->hasExsltSupport(),
    'zip' => function () {
        $file = '/tmp/check.zip';
        $zip = new ZipArchive();
        $zip->open($file, ZipArchive::CREATE | ZipArchive::OVERWRITE);
        $zip->addFromString('name', 'content');
        $zip->close();
        return $zip->open($file) === true && $zip->getFromName('name') === 'content';
    },
];

$problems = [];
foreach ($expected as $extension) {
    if (!extension_loaded($extension)) {
        $problems[] = "$extension: not loaded";
    }
}
foreach ($checks as $name => $check) {
    try {
        if ($check() !== true) {
            $problems[] = "$name: check failed";
        }
    } catch (Throwable $e) {
        $problems[] = "$name: {$e->getMessage()}";
    }
}

echo implode("\n", $problems), "\n";
exit($problems === [] ? 0 : 1);
