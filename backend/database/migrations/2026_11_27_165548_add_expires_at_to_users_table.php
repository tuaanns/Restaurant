<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->timestamp('expires_at')->nullable()->after('is_active');
        });

        // Tài khoản admin chính (id=1 / username='admin') không giới hạn thời hạn;
        // các tài khoản khác mặc định có thời hạn 1 năm kể từ hiện tại.
        \Illuminate\Support\Facades\DB::table('users')
            ->where('id', '!=', 1)
            ->where('username', '!=', 'admin')
            ->update(['expires_at' => \Carbon\Carbon::now()->addYear()]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('expires_at');
        });
    }
};
