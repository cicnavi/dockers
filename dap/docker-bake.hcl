# Per-version settings for the DAP images. Run from the root of the repository:
#
#   docker buildx bake -f dap/docker-bake.hcl       # all of them
#   docker buildx bake -f dap/docker-bake.hcl 86    # only one

group "default" {
  targets = ["82", "83", "84", "85", "86", "08"]
}

target "_dap" {
  context    = "dap"
  dockerfile = "Dockerfile"
  # Load the image into the local Docker, whichever builder is used
  output     = ["type=docker"]
}

# OPcache is compiled into the PHP images from 8.5 on, and pspell is not bundled
# with PHP from 8.4 on.
target "82" {
  inherits = ["_dap"]
  tags     = ["cicnavi/dap:82"]
  args = {
    PHP_VERSION      = "8.2"
    EXTRA_EXTENSIONS = "opcache pspell"
  }
}

target "83" {
  inherits = ["_dap"]
  tags     = ["cicnavi/dap:83"]
  args = {
    PHP_VERSION      = "8.3"
    EXTRA_EXTENSIONS = "opcache pspell"
  }
}

target "84" {
  inherits = ["_dap"]
  tags     = ["cicnavi/dap:84"]
  args = {
    PHP_VERSION      = "8.4"
    EXTRA_EXTENSIONS = "opcache"
  }
}

target "85" {
  inherits = ["_dap"]
  tags     = ["cicnavi/dap:85"]
  args = {
    PHP_VERSION = "8.5"
  }
}

# The Apache variant of the PHP 8.6 image is only available thread-safe (ZTS).
target "86" {
  inherits = ["_dap"]
  tags     = ["cicnavi/dap:86"]
  args = {
    PHP_VERSION = "8.6"

    # No release of these supports PHP 8.6 yet, so they are pinned to a commit
    # that does. Remove each once its next release is out:
    # https://github.com/igbinary/igbinary/issues/428
    IGBINARY_VERSION = "dev-master#938c05d3eb953663b20f4bcc7ca5b4cafb249b52"
    # https://github.com/php-memcached-dev/php-memcached/issues/586
    MEMCACHED_VERSION = "dev-master#f9c47538335df2040a0c2fc2a838ca65e59084fa"
    # https://github.com/krakjoe/pcov/issues/138
    PCOV_VERSION = "dev-develop#3795c08561d69ca7f55f693492de59a65a6a182d"
    # Xdebug 3.5 supports PHP up to 8.5
    XDEBUG_VERSION = "3.6.0alpha1"
  }
}

# The latest PHP 8 has its own Dockerfile, for now.
target "08" {
  inherits   = ["_dap"]
  dockerfile = "08/Dockerfile"
  tags       = ["cicnavi/dap:08"]
}
