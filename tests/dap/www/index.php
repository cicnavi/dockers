<?php

echo 'sapi: ', PHP_SAPI, "\n";
echo 'uid: ', posix_geteuid(), "\n";
echo 'authorization: ', $_SERVER['HTTP_AUTHORIZATION'] ?? '-', "\n";
echo 'client certificate: ', $_SERVER['SSL_CLIENT_ESCAPED_CERT'] ?? '-', "\n";
echo 'xdebug.client_host: ', ini_get('xdebug.client_host'), "\n";
echo 'opcache: ', opcache_get_status(false) ? 'on' : 'off', "\n";
