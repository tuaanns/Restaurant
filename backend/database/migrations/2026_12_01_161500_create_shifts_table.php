<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('shifts', function (Blueprint $table) {
            $table->id();
            $table->string('name', 100);
            $table->string('code', 50)->unique();
            $table->string('start_time', 10)->default('07:00');
            $table->string('end_time', 10)->default('15:00');
            $table->string('description', 255)->nullable();
            $table->boolean('is_active')->default(true);
            $table->integer('sort_order')->default(0);
            $table->timestamps();
        });

        $now = now();
        DB::table('shifts')->insert([
            [
                'name' => 'Ca sáng',
                'code' => 'CA_SANG',
                'start_time' => '07:00',
                'end_time' => '15:00',
                'description' => 'Ca phục vụ buổi sáng - trưa',
                'is_active' => true,
                'sort_order' => 1,
                'created_at' => $now,
                'updated_at' => $now,
            ],
            [
                'name' => 'Ca chiều',
                'code' => 'CA_CHIEU',
                'start_time' => '15:00',
                'end_time' => '23:00',
                'description' => 'Ca phục vụ buổi chiều - tối',
                'is_active' => true,
                'sort_order' => 2,
                'created_at' => $now,
                'updated_at' => $now,
            ],
            [
                'name' => 'Ca tối',
                'code' => 'CA_TOI',
                'start_time' => '17:00',
                'end_time' => '23:00',
                'description' => 'Ca tăng cường khung giờ tối',
                'is_active' => true,
                'sort_order' => 3,
                'created_at' => $now,
                'updated_at' => $now,
            ],
            [
                'name' => 'Toàn ca',
                'code' => 'TOAN_CA',
                'start_time' => '07:00',
                'end_time' => '23:00',
                'description' => 'Toàn thời gian (Quản lý nhà hàng)',
                'is_active' => true,
                'sort_order' => 4,
                'created_at' => $now,
                'updated_at' => $now,
            ],
        ]);
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('shifts');
    }
};
