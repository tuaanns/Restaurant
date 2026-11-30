<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\User;
use App\Services\PosEventService;
use Carbon\Carbon;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    /**
     * Chuẩn hóa dữ liệu tài khoản trả về cho Web & Mobile App
     */
    private function formatUserPayload(User $user): array
    {
        $isPrimary = $user->isPrimaryAdmin();
        $isExpired = $user->isExpired();
        $daysRemaining = null;
        if (!$isPrimary && $user->expires_at) {
            $daysRemaining = (int) Carbon::now()->startOfDay()->diffInDays($user->expires_at->copy()->startOfDay(), false);
        }

        return [
            'id' => $user->id,
            'name' => $user->name,
            'username' => $user->username,
            'email' => $user->email,
            'role' => $user->role, // 'admin' hoặc 'cashier'
            'shift' => $user->shift,
            'phone' => $user->phone,
            'is_active' => (bool) $user->is_active,
            'is_primary_admin' => $isPrimary,
            'expires_at' => $isPrimary || !$user->expires_at ? null : $user->expires_at->toIso8601String(),
            'is_expired' => $isExpired,
            'days_remaining' => $daysRemaining,
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }
    /**
     * Đăng nhập hệ thống POS / Admin
     */
    public function login(Request $request)
    {
        $request->validate([
            'username' => 'required|string',
            'password' => 'required|string',
        ]);

        $loginInput = trim($request->username);

        // Tìm kiếm theo username hoặc email trong CSDL
        $user = User::where('username', $loginInput)
            ->orWhere('email', $loginInput)
            ->first();

        // Hỗ trợ định dạng terminal như thuhang.pos01 -> thuhang
        if (!$user && str_contains($loginInput, '.')) {
            $baseUsername = explode('.', $loginInput)[0];
            $user = User::where('username', $baseUsername)->first();
        }

        if (!$user || !Hash::check($request->password, $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Tên đăng nhập hoặc mật khẩu không chính xác!',
            ], 401);
        }

        if (!$user->is_active) {
            return response()->json([
                'success' => false,
                'code' => 'ACCOUNT_LOCKED',
                'message' => 'Tài khoản này đã bị tạm khóa, vui lòng liên hệ quản trị viên!',
            ], 403);
        }

        if ($user->isExpired()) {
            return response()->json([
                'success' => false,
                'code' => 'ACCOUNT_EXPIRED',
                'message' => 'Tài khoản đã hết hạn sử dụng (1 năm). Vui lòng liên hệ Quản trị viên để gia hạn!',
                'expires_at' => $user->expires_at?->toIso8601String(),
            ], 403);
        }

        // Tạo Sanctum token
        $token = $user->createToken('pos_auth_token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Đăng nhập thành công!',
            'token' => $token,
            'user' => $this->formatUserPayload($user),
        ]);
    }

    /**
     * Lấy thông tin user hiện tại
     */
    public function me(Request $request)
    {
        $user = $request->user();
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Chưa đăng nhập',
            ], 401);
        }

        if (!$user->is_active) {
            return response()->json([
                'success' => false,
                'code' => 'ACCOUNT_LOCKED',
                'message' => 'Tài khoản này đã bị tạm khóa, vui lòng liên hệ quản trị viên!',
            ], 403);
        }

        if ($user->isExpired()) {
            return response()->json([
                'success' => false,
                'code' => 'ACCOUNT_EXPIRED',
                'message' => 'Tài khoản đã hết hạn sử dụng (1 năm). Vui lòng liên hệ Quản trị viên để gia hạn!',
                'expires_at' => $user->expires_at?->toIso8601String(),
            ], 403);
        }

        return response()->json([
            'success' => true,
            'user' => $this->formatUserPayload($user),
        ]);
    }

    /**
     * Đăng xuất hệ thống
     */
    public function logout(Request $request)
    {
        if ($request->user()) {
            $request->user()->currentAccessToken()->delete();
        }

        return response()->json([
            'success' => true,
            'message' => 'Đã đăng xuất thành công!'
        ]);
    }

    /**
     * Lấy danh sách tài khoản (cho quản trị viên)
     */
    public function getUsers()
    {
        $users = User::orderBy('id')->get()->map(fn (User $u) => $this->formatUserPayload($u));

        return response()->json([
            'success' => true,
            'users' => $users
        ]);
    }

    /**
     * Tạo tài khoản nhân viên mới (Admin) - Tùy chọn số năm sử dụng (mặc định 1 năm)
     */
    public function createUser(Request $request)
    {
        $request->validate([
            'name' => 'required|string',
            'username' => 'required|string|unique:users,username',
            'email' => 'required|email|unique:users,email',
            'password' => 'required|string|min:6',
            'role' => 'required|in:admin,cashier',
            'shift' => 'nullable|string',
            'phone' => 'nullable|string',
            'duration_years' => 'nullable|integer|min:1|max:20',
        ]);

        $years = max(1, min(20, (int) $request->input('duration_years', 1)));

        $user = User::create([
            'name' => $request->name,
            'username' => $request->username,
            'email' => $request->email,
            'password' => Hash::make($request->password),
            'role' => $request->role,
            'shift' => $request->input('shift', 'Ca sáng (07:00 - 15:00)'),
            'phone' => $request->input('phone', ''),
            'is_active' => true,
            'expires_at' => Carbon::now()->addYears($years),
        ]);

        PosEventService::emit('user_updated', ['user_id' => $user->id, 'action' => 'created']);

        return response()->json([
            'success' => true,
            'message' => "Đã tạo tài khoản thành công (thời hạn {$years} năm)!",
            'user' => $this->formatUserPayload($user)
        ]);
    }

    /**
     * Import danh sách nhân viên từ Excel / CSV (hàng loạt)
     */
    public function importUsers(Request $request)
    {
        $request->validate([
            'users' => 'required|array',
            'users.*.name' => 'required|string',
        ]);

        $imported = 0;
        $createdUsers = [];
        $usersData = $request->users;

        DB::beginTransaction();
        try {
            foreach ($usersData as $row) {
                $name = trim($row['name'] ?? '');
                if (!$name) continue;

                // Username: nếu trống, tự sinh từ tên slug + số
                $username = !empty($row['username']) ? trim($row['username']) : '';
                if (!$username) {
                    $baseSlug = Str::slug($name, '');
                    $candidate = $baseSlug ?: 'staff';
                    $count = 1;
                    $username = $candidate;
                    while (User::where('username', $username)->exists()) {
                        $username = $candidate . $count;
                        $count++;
                    }
                } else {
                    if (User::where('username', $username)->exists()) {
                        $username = $username . '_' . Str::random(3);
                    }
                }

                // Email: nếu trống, tự sinh theo username@aura.vn
                $email = !empty($row['email']) ? trim($row['email']) : '';
                if (!$email) {
                    $email = $username . '@aura.vn';
                    $count = 1;
                    while (User::where('email', $email)->exists()) {
                        $email = $username . $count . '@aura.vn';
                        $count++;
                    }
                } else {
                    if (User::where('email', $email)->exists()) {
                        $email = Str::before($email, '@') . '_' . Str::random(3) . '@' . Str::after($email, '@');
                    }
                }

                // Password: mặc định 123456 nếu trống
                $password = !empty($row['password']) ? trim($row['password']) : '123456';

                // Role: 'admin' hoặc 'cashier'
                $rawRole = strtolower(trim($row['role'] ?? 'cashier'));
                $role = 'cashier';
                if (in_array($rawRole, ['admin', 'quan tri', 'quản trị', 'quan ly', 'quản lý', 'manager'])) {
                    $role = 'admin';
                }

                $shift = !empty($row['shift']) ? trim($row['shift']) : 'Ca sáng (07:00 - 15:00)';
                $phone = !empty($row['phone']) ? trim($row['phone']) : '';

                $user = User::create([
                    'name' => $name,
                    'username' => $username,
                    'email' => $email,
                    'password' => Hash::make($password),
                    'role' => $role,
                    'shift' => $shift,
                    'phone' => $phone,
                    'is_active' => true,
                    'expires_at' => Carbon::now()->addYear(),
                ]);

                $createdUsers[] = $this->formatUserPayload($user);
                $imported++;
            }
            DB::commit();
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi import nhân viên: ' . $e->getMessage()
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => "Đã nhập thành công {$imported} nhân viên vào hệ thống!",
            'imported_count' => $imported,
            'users' => $createdUsers
        ]);
    }

    /**
     * Cập nhật thông tin tài khoản nhân viên (Admin)
     */
    public function updateUser(Request $request, $id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Không tìm thấy tài khoản nhân viên!'
            ], 404);
        }

        $request->validate([
            'name' => 'required|string|max:255',
            'username' => 'required|string|max:255|unique:users,username,' . $id,
            'email' => 'required|email|max:255|unique:users,email,' . $id,
            'password' => 'nullable|string|min:6',
            'role' => 'required|in:admin,cashier',
            'shift' => 'nullable|string',
            'phone' => 'nullable|string',
            'is_active' => 'nullable|boolean',
            'duration_years' => 'nullable|integer|min:1|max:20',
        ]);

        $userData = [
            'name' => $request->name,
            'username' => $request->username,
            'email' => $request->email,
            'role' => $request->role,
            'shift' => $request->input('shift', $user->shift),
            'phone' => $request->input('phone', ''),
            'is_active' => $request->has('is_active') ? (bool)$request->is_active : $user->is_active,
        ];

        // Nếu có nhập mật khẩu mới thì cập nhật, ngược lại giữ nguyên mật khẩu cũ
        if ($request->filled('password')) {
            $userData['password'] = Hash::make($request->password);
        }

        // Cho phép đặt lại thời hạn (tính từ hôm nay) khi chỉnh sửa nhân viên (trừ Admin gốc)
        if ($request->filled('duration_years') && !$user->isPrimaryAdmin()) {
            $years = max(1, min(20, (int) $request->input('duration_years')));
            $userData['expires_at'] = Carbon::now()->addYears($years);
        }

        $user->update($userData);

        PosEventService::emit('user_updated', ['user_id' => $user->id, 'action' => 'updated']);

        return response()->json([
            'success' => true,
            'message' => 'Cập nhật thông tin nhân viên thành công!',
            'user' => $this->formatUserPayload($user->fresh())
        ]);
    }

    /**
     * Gia hạn thời gian sử dụng tài khoản thêm 1 năm (Admin)
     */
    public function renewUser(Request $request, $id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Không tìm thấy tài khoản nhân viên!'
            ], 404);
        }

        if ($user->isPrimaryAdmin()) {
            return response()->json([
                'success' => true,
                'message' => 'Tài khoản Quản trị viên chính không giới hạn thời hạn sử dụng.',
                'user' => $this->formatUserPayload($user)
            ]);
        }

        $years = (int) $request->input('years', 1);
        $years = max(1, min(20, $years));

        $baseDate = ($user->expires_at && $user->expires_at->isFuture())
            ? $user->expires_at->copy()
            : Carbon::now();

        $user->expires_at = $baseDate->addYears($years);
        $user->save();

        PosEventService::emit('user_updated', [
            'user_id' => $user->id,
            'action' => 'renewed',
            'expires_at' => $user->expires_at->toIso8601String(),
        ]);

        return response()->json([
            'success' => true,
            'message' => "Đã gia hạn tài khoản thêm {$years} năm (đến " . $user->expires_at->format('d/m/Y') . ")!",
            'user' => $this->formatUserPayload($user->fresh())
        ]);
    }

    /**
     * Xóa tài khoản nhân viên (Admin)
     */
    public function deleteUser(Request $request, $id)
    {
        $user = User::find($id);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Không tìm thấy tài khoản nhân viên cần xóa!'
            ], 404);
        }

        // Không cho phép xóa tài khoản admin gốc
        if ($user->id == 1 || $user->username === 'admin') {
            return response()->json([
                'success' => false,
                'message' => 'Không thể xóa tài khoản Quản trị viên chính (admin)!'
            ], 400);
        }

        // Không cho phép xóa chính mình nếu trùng ID
        $currentUser = $request->user();
        if ($currentUser && $currentUser->id == $user->id) {
            return response()->json([
                'success' => false,
                'message' => 'Bạn không thể tự xóa tài khoản đang đăng nhập!'
            ], 400);
        }

        // Đảm bảo hệ thống còn ít nhất 1 tài khoản Admin
        if ($user->role === 'admin') {
            $adminCount = User::where('role', 'admin')->count();
            if ($adminCount <= 1) {
                return response()->json([
                    'success' => false,
                    'message' => 'Không thể xóa vì hệ thống cần ít nhất một Quản trị viên!'
                ], 400);
            }
        }

        $user->delete();

        return response()->json([
            'success' => true,
            'message' => 'Đã xóa tài khoản nhân viên thành công!'
        ]);
    }
}

