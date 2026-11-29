<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Model User - Quản lý nhân sự và phân quyền (Admin / Thu ngân)
 */
class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    protected $fillable = [
        'name',
        'username',
        'email',
        'password',
        'role',
        'shift',
        'phone',
        'is_active',
        'expires_at',
    ];

    protected $hidden = [
        'password',
        'remember_token',
    ];

    protected $casts = [
        'password' => 'hashed',
        'is_active' => 'boolean',
        'expires_at' => 'datetime',
    ];

    /**
     * Kiểm tra tài khoản quản trị viên gốc (miễn thời hạn)
     */
    public function isPrimaryAdmin(): bool
    {
        return (int) $this->id === 1 || $this->username === 'admin';
    }

    /**
     * Kiểm tra tài khoản đã hết hạn sử dụng chưa
     */
    public function isExpired(): bool
    {
        if ($this->isPrimaryAdmin() || !$this->expires_at) {
            return false;
        }
        return $this->expires_at->isPast();
    }

    /**
     * Kiểm tra vai trò Admin (Quản trị viên nhà hàng)
     */
    public function isAdmin(): bool
    {
        return $this->role === 'admin';
    }

    /**
     * Kiểm tra vai trò Thu ngân (Cashier)
     */
    public function isCashier(): bool
    {
        return $this->role === 'cashier';
    }
}
