<?php

declare(strict_types=1);

namespace Dap\Tests;

use Dap\Sample;
use PHPUnit\Framework\TestCase;

require_once __DIR__ . '/../src/Sample.php';

class SampleTest extends TestCase
{
    // Leaves one of the three lines uncovered, which the coverage checks expect.
    public function testIsPositive(): void
    {
        $this->assertTrue((new Sample())->isPositive(1));
    }
}
