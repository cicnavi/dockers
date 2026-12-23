<?php

declare(strict_types=1);

namespace Dap;

class Sample
{
    public function isPositive(int $number): bool
    {
        if ($number > 0) {
            return true;
        }

        return false;
    }
}
