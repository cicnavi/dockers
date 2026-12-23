# Per-version settings for the DAP images built from the shared Dockerfile.
# Run from the root of the repository:
#
#   docker buildx bake -f dap/docker-bake.hcl       # all of them
#   docker buildx bake -f dap/docker-bake.hcl 86    # only one

group "default" {
  targets = ["85", "86"]
}

target "_dap" {
  context    = "dap"
  dockerfile = "Dockerfile"
  # Load the image into the local Docker, whichever builder is used
  output     = ["type=docker"]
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
