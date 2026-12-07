<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        // SeaBank Philippines was renamed MariBank Philippines (2025).
        DB::table('wallets')->where('provider', 'seabank')->update(['provider' => 'maribank']);
    }

    public function down(): void
    {
        // Not reversible: there's no telling which MariBank wallets were once SeaBank.
    }
};
