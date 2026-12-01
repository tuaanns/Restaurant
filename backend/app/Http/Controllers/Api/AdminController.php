<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Category;
use App\Models\DiningTable;
use App\Models\Area;
use App\Models\User;
use App\Models\Shift;
use App\Models\StaffSchedule;
use App\Models\Customer;
use App\Models\Promotion;
use App\Models\CashTransaction;
use App\Models\BankAccount;
use App\Services\CashBookService;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AdminController extends Controller
{
    protected CashBookService $cashBookService;

    public function __construct(CashBookService $cashBookService)
    {
        $this->cashBookService = $cashBookService;
    }

    /**
     * Báo cáo thống kê doanh thu & hoạt động nhà hàng
     */
    public function getStats()
    {
        $today = Carbon::today();
        $yesterday = Carbon::yesterday();

        // Tổng doanh thu từ các đơn hôm nay (chỉ tính đơn đã thanh toán 'paid' hôm nay hoặc đơn hôm nay)
        $todayOrders = Order::where(function ($q) use ($today) {
            $q->whereDate('paid_at', $today)
              ->orWhereDate('created_at', $today);
        })->get();
        $totalRevenue = (float)$todayOrders->where('status', 'paid')->sum('total_amount');

        $paidOrdersCount = $todayOrders->where('status', 'paid')->count();
        $activeWithItemsCount = $todayOrders->where('status', 'active')->where('total_amount', '>', 0)->count();

        // So sánh với hôm qua để tính tăng trưởng thực tế (chỉ tính đơn đã thanh toán 'paid')
        $yesterdayOrders = Order::where(function ($q) use ($yesterday) {
            $q->whereDate('paid_at', $yesterday)
              ->orWhereDate('created_at', $yesterday);
        })->get();
        $yesterdayRevenue = (float)$yesterdayOrders->where('status', 'paid')->sum('total_amount');
        $yesterdayOrdersCount = $yesterdayOrders->where('status', 'paid')->count();

        $revenueGrowth = 0.0;
        if ($yesterdayRevenue > 0) {
            $revenueGrowth = round((($totalRevenue - $yesterdayRevenue) / $yesterdayRevenue) * 100, 1);
        } elseif ($totalRevenue > 0) {
            $revenueGrowth = 100.0;
        }

        $ordersGrowth = 0.0;
        if ($yesterdayOrdersCount > 0) {
            $ordersGrowth = round((($paidOrdersCount - $yesterdayOrdersCount) / $yesterdayOrdersCount) * 100, 1);
        } elseif ($paidOrdersCount > 0) {
            $ordersGrowth = 100.0;
        }

        // Top món bán chạy hôm nay (chỉ tính các món thuộc menu đang kích hoạt và từ đơn đã thanh toán)
        $todayPaidOrderIds = $todayOrders->where('status', 'paid')->pluck('id');
        $topProductsToday = OrderItem::join('products', 'order_items.product_name', '=', 'products.name')
            ->where('products.is_active', 1)
            ->whereIn('order_items.order_id', $todayPaidOrderIds)
            ->select('order_items.product_name', DB::raw('SUM(order_items.quantity) as total_qty'), DB::raw('SUM(order_items.subtotal) as total_sales'))
            ->groupBy('order_items.product_name')
            ->orderByDesc('total_qty')
            ->limit(5)
            ->get();

        // Top món bán chạy toàn thời gian (chỉ tính các món thuộc menu đang kích hoạt và từ đơn đã thanh toán)
        $topProductsAllTime = OrderItem::join('products', 'order_items.product_name', '=', 'products.name')
            ->join('orders', 'order_items.order_id', '=', 'orders.id')
            ->where('orders.status', 'paid')
            ->where('products.is_active', 1)
            ->select('order_items.product_name', DB::raw('SUM(order_items.quantity) as total_qty'), DB::raw('SUM(order_items.subtotal) as total_sales'))
            ->groupBy('order_items.product_name')
            ->orderByDesc('total_qty')
            ->limit(5)
            ->get();

        // Thống kê theo phương thức thanh toán hôm nay (chỉ tính đơn đã thanh toán 'paid')
        $paymentMethodsToday = [
            'cash' => (float)$todayOrders->where('status', 'paid')->where('payment_method', 'cash')->sum('total_amount'),
            'qr_banking' => (float)$todayOrders->where('status', 'paid')->where('payment_method', 'qr_banking')->sum('total_amount'),
            'card' => (float)$todayOrders->where('status', 'paid')->where('payment_method', 'card')->sum('total_amount'),
        ];

        // Thống kê theo phương thức thanh toán toàn thời gian (chỉ tính đơn đã thanh toán 'paid')
        $paymentMethodsAllTime = [
            'cash' => (float)Order::where('status', 'paid')->where('payment_method', 'cash')->sum('total_amount'),
            'qr_banking' => (float)Order::where('status', 'paid')->where('payment_method', 'qr_banking')->sum('total_amount'),
            'card' => (float)Order::where('status', 'paid')->where('payment_method', 'card')->sum('total_amount'),
        ];

        // Số bàn đang phục vụ
        $occupiedTables = DiningTable::where('status', 'occupied')->count();
        $billingTables = DiningTable::where('status', 'billing')->count();
        $emptyTables = DiningTable::where('status', 'empty')->count();

        // Biểu đồ theo giờ trong ngày hôm nay (08:00 - 22:00)
        $hourlySlots = ['08:00', '10:00', '12:00', '14:00', '16:00', '18:00', '20:00', '22:00'];
        $hourlyData = [];
        foreach ($hourlySlots as $slot) {
            $h = (int)substr($slot, 0, 2);
            $slotOrders = $todayOrders->filter(function ($order) use ($h) {
                $time = $order->paid_at ? Carbon::parse($order->paid_at) : Carbon::parse($order->created_at);
                $orderHour = $time->hour;
                return $orderHour >= $h && $orderHour < ($h + 2);
            });
            $hourlyData[] = [
                'time' => $slot,
                'revenue' => (float)$slotOrders->where('status', 'paid')->sum('total_amount'),
                'orders' => $slotOrders->where('status', 'paid')->count(),
            ];
        }

        // Biểu đồ 7 ngày gần nhất (chỉ tính đơn đã thanh toán 'paid')
        $sevenDaysData = [];
        $dayNames = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
        for ($i = 6; $i >= 0; $i--) {
            $d = Carbon::today()->subDays($i);
            $dayOrders = Order::whereDate('created_at', $d)->get();
            $label = $i === 0 ? 'Hôm nay' : ($dayNames[$d->dayOfWeek] . ' ' . $d->format('d/m'));
            $sevenDaysData[] = [
                'time' => $label,
                'revenue' => (float)$dayOrders->where('status', 'paid')->sum('total_amount'),
                'orders' => $dayOrders->where('status', 'paid')->count(),
            ];
        }

        // Biểu đồ 30 ngày gần nhất (nhóm theo 4 tuần, chỉ tính đơn đã thanh toán 'paid')
        $thirtyDaysData = [];
        for ($w = 3; $w >= 0; $w--) {
            $startWeek = Carbon::today()->subDays($w * 7 + 6)->startOfDay();
            $endWeek = Carbon::today()->subDays($w * 7)->endOfDay();
            $weekOrders = Order::whereBetween('created_at', [$startWeek, $endWeek])->get();
            $label = $w === 0 ? 'Tuần này' : ('Tuần ' . (4 - $w) . ' (' . $startWeek->format('d/m') . ')');
            $thirtyDaysData[] = [
                'time' => $label,
                'revenue' => (float)$weekOrders->where('status', 'paid')->sum('total_amount'),
                'orders' => $weekOrders->where('status', 'paid')->count(),
            ];
        }

        // Thống kê món bị hủy hôm nay
        $todayCancelledQuery = OrderItem::leftJoin('orders', 'order_items.order_id', '=', 'orders.id')
            ->leftJoin('dining_tables', 'orders.table_id', '=', 'dining_tables.id')
            ->where(function ($q) {
                $q->where('order_items.status', 'cancelled')
                  ->orWhere('orders.status', 'cancelled');
            })
            ->whereDate('order_items.updated_at', $today);

        $cancelledStatsToday = [
            'total_qty' => (int)(clone $todayCancelledQuery)->sum('order_items.quantity'),
            'total_value' => (float)(clone $todayCancelledQuery)->sum('order_items.subtotal'),
            'count' => (int)(clone $todayCancelledQuery)->count(),
        ];

        $cancelledProductsToday = (clone $todayCancelledQuery)
            ->select(
                'order_items.product_name',
                'order_items.unit',
                DB::raw('SUM(order_items.quantity) as total_qty'),
                DB::raw('SUM(order_items.subtotal) as total_value'),
                DB::raw('MAX(order_items.note) as reason'),
                DB::raw('MAX(order_items.updated_at) as cancelled_at')
            )
            ->groupBy('order_items.product_name', 'order_items.unit')
            ->orderByDesc('total_qty')
            ->get();

        $cancelledListToday = (clone $todayCancelledQuery)
            ->select(
                'order_items.id',
                'order_items.product_name',
                'order_items.quantity',
                'order_items.price',
                'order_items.subtotal',
                'order_items.unit',
                'order_items.note',
                'order_items.updated_at as cancelled_at',
                'orders.order_code',
                'dining_tables.name as table_name'
            )
            ->orderByDesc('order_items.updated_at')
            ->limit(10)
            ->get();

        // Thống kê món bị hủy toàn thời gian
        $allCancelledQuery = OrderItem::leftJoin('orders', 'order_items.order_id', '=', 'orders.id')
            ->leftJoin('dining_tables', 'orders.table_id', '=', 'dining_tables.id')
            ->where(function ($q) {
                $q->where('order_items.status', 'cancelled')
                  ->orWhere('orders.status', 'cancelled');
            });

        $cancelledStatsAllTime = [
            'total_qty' => (int)(clone $allCancelledQuery)->sum('order_items.quantity'),
            'total_value' => (float)(clone $allCancelledQuery)->sum('order_items.subtotal'),
            'count' => (int)(clone $allCancelledQuery)->count(),
        ];

        $cancelledProductsAllTime = (clone $allCancelledQuery)
            ->select(
                'order_items.product_name',
                'order_items.unit',
                DB::raw('SUM(order_items.quantity) as total_qty'),
                DB::raw('SUM(order_items.subtotal) as total_value'),
                DB::raw('MAX(order_items.note) as reason'),
                DB::raw('MAX(order_items.updated_at) as cancelled_at')
            )
            ->groupBy('order_items.product_name', 'order_items.unit')
            ->orderByDesc('total_qty')
            ->get();

        $cancelledListAllTime = (clone $allCancelledQuery)
            ->select(
                'order_items.id',
                'order_items.product_name',
                'order_items.quantity',
                'order_items.price',
                'order_items.subtotal',
                'order_items.unit',
                'order_items.note',
                'order_items.updated_at as cancelled_at',
                'orders.order_code',
                'dining_tables.name as table_name'
            )
            ->orderByDesc('order_items.updated_at')
            ->limit(10)
            ->get();

        return response()->json([
            'success' => true,
            'stats' => [
                'total_revenue' => (float)$totalRevenue,
                'paid_orders_count' => $paidOrdersCount,
                'active_orders_count' => $activeWithItemsCount,
                'total_orders_today' => $paidOrdersCount + $activeWithItemsCount,
                'occupied_tables' => $occupiedTables,
                'billing_tables' => $billingTables,
                'empty_tables' => $emptyTables,
                'revenue_growth' => $revenueGrowth,
                'orders_growth' => $ordersGrowth,
                'yesterday_revenue' => (float)$yesterdayRevenue,
                'yesterday_orders_count' => $yesterdayOrdersCount,
                'top_products_today' => $topProductsToday,
                'top_products' => $topProductsAllTime,
                'payment_breakdown_today' => $paymentMethodsToday,
                'payment_breakdown' => $paymentMethodsAllTime,
                'cancelled_stats_today' => $cancelledStatsToday,
                'cancelled_products_today' => $cancelledProductsToday,
                'cancelled_list_today' => $cancelledListToday,
                'cancelled_stats' => $cancelledStatsAllTime,
                'cancelled_products' => $cancelledProductsAllTime,
                'cancelled_list' => $cancelledListAllTime,
                'cashiers_count' => User::where('role', 'cashier')->count(),
                'hourly_data' => $hourlyData,
                'seven_days_data' => $sevenDaysData,
                'thirty_days_data' => $thirtyDaysData,
            ]
        ]);
    }

    /**
     * Thêm món mới vào thực đơn (lưu vào CSDL)
     * Mã món tự động sinh theo format: MON + số thứ tự tăng dần (VD: MON001, MON002...)
     */
    public function addProduct(Request $request)
    {
        $request->validate([
            'category_id' => 'required|exists:categories,id',
            'name' => 'required|string',
            'price' => 'required|numeric|min:0',
            'unit' => 'nullable|string',
        ]);

        // Tự động sinh mã món theo ID tiếp theo
        $lastProduct = Product::orderBy('id', 'desc')->first();
        $nextNum = $lastProduct ? ($lastProduct->id + 1) : 1;
        $autoCode = 'MON' . str_pad($nextNum, 3, '0', STR_PAD_LEFT);

        $product = Product::create([
            'category_id' => $request->category_id,
            'name' => $request->name,
            'code' => $autoCode,
            'price' => $request->price,
            'unit' => $request->input('unit', 'phần'),
            'description' => $request->input('description', ''),
            'is_active' => true,
            'is_popular' => false,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm món mới vào thực đơn thành công!',
            'product' => $product
        ]);
    }

    /**
     * Import danh sách món ăn từ Excel / CSV (hàng loạt)
     */
    public function importProducts(Request $request)
    {
        $request->validate([
            'products' => 'required|array',
            'products.*.name' => 'required|string',
        ]);

        $imported = 0;
        $createdProducts = [];
        $productsData = $request->products;

        $lastProduct = Product::orderBy('id', 'desc')->first();
        $nextNum = $lastProduct ? ($lastProduct->id + 1) : 1;

        $categoriesByName = Category::all()->keyBy(function($item) {
            return mb_strtolower(trim($item->name));
        });
        $defaultCat = Category::orderBy('id')->first();

        DB::beginTransaction();
        try {
            foreach ($productsData as $row) {
                $name = trim($row['name'] ?? '');
                if (!$name) continue;

                $categoryId = $row['category_id'] ?? null;
                $categoryName = trim($row['category_name'] ?? '');

                if (!$categoryId && $categoryName) {
                    $lookupKey = mb_strtolower($categoryName);
                    if ($categoriesByName->has($lookupKey)) {
                        $categoryId = $categoriesByName->get($lookupKey)->id;
                    } else {
                        $newCat = Category::create([
                            'name' => $categoryName,
                            'code' => Str::slug($categoryName, '_') ?: ('cat_' . (Category::count() + 1)),
                            'sort_order' => Category::count() + 1
                        ]);
                        $categoriesByName->put($lookupKey, $newCat);
                        $categoryId = $newCat->id;
                    }
                }

                if (!$categoryId) {
                    $categoryId = $defaultCat ? $defaultCat->id : 1;
                }

                // Mã món
                $code = trim($row['code'] ?? '');
                if (!$code) {
                    $code = 'MON' . str_pad($nextNum, 3, '0', STR_PAD_LEFT);
                    $nextNum++;
                } else {
                    $exists = Product::where('code', $code)->exists();
                    if ($exists) {
                        $code = $code . '_' . Str::random(3);
                    }
                }

                $price = isset($row['price']) ? floatval($row['price']) : 0;
                $unit = !empty($row['unit']) ? trim($row['unit']) : 'phần';
                $description = $row['description'] ?? '';

                $product = Product::create([
                    'category_id' => $categoryId,
                    'name' => $name,
                    'code' => $code,
                    'price' => max(0, $price),
                    'unit' => $unit,
                    'description' => $description,
                    'is_active' => true,
                    'is_popular' => false,
                ]);

                $createdProducts[] = $product;
                $imported++;
            }
            DB::commit();
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi import món ăn: ' . $e->getMessage()
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => "Đã nhập thành công {$imported} món ăn vào thực đơn!",
            'imported_count' => $imported,
            'products' => $createdProducts
        ]);
    }

    /**
     * Xóa món khỏi thực đơn (CSDL)
     */
    public function deleteProduct($id)
    {
        $product = Product::findOrFail($id);
        $product->delete();

        return response()->json([
            'success' => true,
            'message' => 'Đã xóa món khỏi thực đơn!'
        ]);
    }

    /**
     * Sửa thông tin món ăn
     */
    public function updateProduct(Request $request, $id)
    {
        $product = Product::findOrFail($id);
        $product->update($request->only(['name', 'price', 'unit', 'category_id', 'description', 'is_popular']));
        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật món!',
            'product' => $product->fresh()
        ]);
    }

    // ============================================================
    //  CATEGORY (NHÓM THỰC ĐƠN) CRUD
    // ============================================================

    /**
     * Lấy danh sách tất cả nhóm thực đơn
     */
    public function getCategories()
    {
        $categories = Category::withCount('products')->orderBy('sort_order')->get();
        return response()->json([
            'success' => true,
            'categories' => $categories
        ]);
    }

    /**
     * Thêm nhóm thực đơn mới
     */
    public function addCategory(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'icon' => 'nullable|string|max:10',
            'sort_order' => 'nullable|integer',
        ]);

        $category = Category::create([
            'name' => $request->name,
            'icon' => $request->input('icon', '🍽️'),
            'sort_order' => $request->input('sort_order', Category::max('sort_order') + 1),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm nhóm mới thành công!',
            'category' => $category
        ]);
    }

    /**
     * Sửa nhóm thực đơn
     */
    public function updateCategory(Request $request, $id)
    {
        $category = Category::findOrFail($id);
        $request->validate([
            'name' => 'required|string|max:100',
            'icon' => 'nullable|string|max:10',
            'sort_order' => 'nullable|integer',
        ]);
        $category->update($request->only(['name', 'icon', 'sort_order']));
        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật nhóm!',
            'category' => $category->fresh()->loadCount('products')
        ]);
    }

    /**
     * Xóa nhóm thực đơn
     * Không cho xóa nếu nhóm có món ăn liên kết
     */
    public function deleteCategory($id)
    {
        $category = Category::withCount('products')->findOrFail($id);
        if ($category->products_count > 0) {
            return response()->json([
                'success' => false,
                'message' => "Không thể xóa! Nhóm này đang có {$category->products_count} món ăn. Hãy chuyển hoặc xóa các món trước."
            ], 422);
        }
        $category->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa nhóm thực đơn!'
        ]);
    }

    /**
     * Quản lý Khách hàng - Danh sách
     */
    public function getCustomers()
    {
        $customers = Customer::withCount('orders')
            ->withSum(['orders as total_spent' => function ($q) {
                $q->where('status', 'paid');
            }], 'total_amount')
            ->orderBy('id', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'customers' => $customers
        ]);
    }

    /**
     * Thêm khách hàng mới
     */
    public function addCustomer(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:150',
            'phone' => 'nullable|string|max:30',
            'membership_tier' => 'nullable|string|max:50',
            'discount_percent' => 'nullable|numeric|min:0|max:100',
        ]);

        $customer = Customer::create([
            'name' => $request->name,
            'phone' => $request->phone ?: null,
            'membership_tier' => $request->membership_tier ?: 'Khách mới',
            'discount_percent' => $request->discount_percent ?: 0,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm khách hàng thành công!',
            'customer' => $customer
        ]);
    }

    /**
     * Import danh sách khách hàng từ Excel / CSV (hàng loạt)
     */
    public function importCustomers(Request $request)
    {
        $request->validate([
            'customers' => 'required|array',
            'customers.*.name' => 'required|string',
        ]);

        $imported = 0;
        $createdCustomers = [];
        $customersData = $request->customers;

        DB::beginTransaction();
        try {
            foreach ($customersData as $row) {
                $name = trim($row['name'] ?? '');
                if (!$name) continue;

                $phone = !empty($row['phone']) ? trim($row['phone']) : null;
                $tier = !empty($row['membership_tier']) ? trim($row['membership_tier']) : 'Hội viên';
                $discount = isset($row['discount_percent']) ? floatval($row['discount_percent']) : 0;

                // Nếu có SĐT, kiểm tra xem khách đã tồn tại chưa để cập nhật hoặc tạo mới
                if ($phone) {
                    $customer = Customer::where('phone', $phone)->first();
                    if ($customer) {
                        $customer->update([
                            'name' => $name,
                            'membership_tier' => $tier,
                            'discount_percent' => max(0, min(100, $discount)),
                        ]);
                        $createdCustomers[] = $customer;
                        $imported++;
                        continue;
                    }
                }

                $customer = Customer::create([
                    'name' => $name,
                    'phone' => $phone,
                    'membership_tier' => $tier,
                    'discount_percent' => max(0, min(100, $discount)),
                ]);

                $createdCustomers[] = $customer;
                $imported++;
            }
            DB::commit();
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi import khách hàng: ' . $e->getMessage()
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => "Đã nhập thành công {$imported} khách hàng!",
            'imported_count' => $imported,
            'customers' => $createdCustomers
        ]);
    }

    /**
     * Cập nhật thông tin khách hàng
     */
    public function updateCustomer(Request $request, $id)
    {
        $customer = Customer::findOrFail($id);
        $request->validate([
            'name' => 'required|string|max:150',
            'phone' => 'nullable|string|max:30',
            'membership_tier' => 'nullable|string|max:50',
            'discount_percent' => 'nullable|numeric|min:0|max:100',
        ]);

        $customer->update([
            'name' => $request->name,
            'phone' => $request->phone ?: null,
            'membership_tier' => $request->membership_tier ?: 'Khách mới',
            'discount_percent' => $request->discount_percent ?: 0,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật khách hàng!',
            'customer' => $customer
        ]);
    }

    /**
     * Xóa khách hàng
     */
    public function deleteCustomer($id)
    {
        $customer = Customer::findOrFail($id);
        $customer->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa khách hàng!'
        ]);
    }

    /**
     * ─── QUẢN LÝ PHÒNG/BÀN (TABLES) ───
     */
    public function getTables()
    {
        $tables = DiningTable::with('area')
            ->orderBy('area_id')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return response()->json([
            'success' => true,
            'tables' => $tables
        ]);
    }

    public function addTable(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'area_id' => 'required|exists:areas,id',
            'capacity' => 'nullable|integer|min:1',
            'sort_order' => 'nullable|integer',
            'notes' => 'nullable|string|max:255',
            'status' => 'nullable|string'
        ]);

        $maxSort = DiningTable::where('area_id', $request->area_id)->max('sort_order') ?? 0;
        $table = DiningTable::create([
            'name' => $request->name,
            'area_id' => $request->area_id,
            'capacity' => $request->capacity ?: 4,
            'sort_order' => $request->sort_order !== null ? intval($request->sort_order) : ($maxSort + 1),
            'notes' => $request->notes,
            'status' => $request->status ?: 'empty',
            'guest_count' => 0,
            'is_takeaway' => false,
            'is_vip' => false
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm phòng/bàn thành công!',
            'table' => $table->load('area')
        ]);
    }

    public function updateTable(Request $request, $id)
    {
        $table = DiningTable::findOrFail($id);
        $request->validate([
            'name' => 'required|string|max:100',
            'area_id' => 'required|exists:areas,id',
            'capacity' => 'nullable|integer|min:1',
            'sort_order' => 'nullable|integer',
            'notes' => 'nullable|string|max:255',
            'status' => 'nullable|string'
        ]);

        $table->update([
            'name' => $request->name,
            'area_id' => $request->area_id,
            'capacity' => $request->capacity ?: $table->capacity,
            'sort_order' => $request->sort_order !== null ? intval($request->sort_order) : $table->sort_order,
            'notes' => $request->notes,
            'status' => $request->status ?: $table->status
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật phòng/bàn!',
            'table' => $table->fresh()->load('area')
        ]);
    }

    public function deleteTable($id)
    {
        $table = DiningTable::findOrFail($id);
        if ($table->status === 'occupied' || $table->status === 'billing') {
            return response()->json([
                'success' => false,
                'message' => 'Bàn đang có khách hoặc chờ thanh toán! Không thể xóa.'
            ], 422);
        }

        $table->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa phòng/bàn!'
        ]);
    }

    public function importTables(Request $request)
    {
        $request->validate([
            'tables' => 'required|array',
            'tables.*.name' => 'required|string|max:100',
        ]);

        $imported = 0;
        $tablesData = $request->tables;

        foreach ($tablesData as $row) {
            $areaId = $row['area_id'] ?? null;
            if (!$areaId && !empty($row['area_name'])) {
                $area = Area::firstOrCreate(
                    ['name' => trim($row['area_name'])],
                    ['code' => Str::slug($row['area_name'], '_'), 'sort_order' => Area::count() + 1]
                );
                $areaId = $area->id;
            }

            if (!$areaId) {
                $defaultArea = Area::first();
                $areaId = $defaultArea ? $defaultArea->id : 1;
            }

            DiningTable::create([
                'name' => trim($row['name']),
                'area_id' => $areaId,
                'capacity' => isset($row['capacity']) && intval($row['capacity']) > 0 ? intval($row['capacity']) : 4,
                'sort_order' => isset($row['sort_order']) && intval($row['sort_order']) > 0 ? intval($row['sort_order']) : ($imported + 1),
                'notes' => $row['notes'] ?? null,
                'status' => $row['status'] ?? 'empty',
                'guest_count' => 0,
                'is_takeaway' => false,
                'is_vip' => false
            ]);
            $imported++;
        }

        return response()->json([
            'success' => true,
            'message' => "Đã import thành công {$imported} phòng/bàn!",
            'imported_count' => $imported
        ]);
    }

    /**
     * ─── QUẢN LÝ KHU VỰC (AREAS) ───
     */
    public function getAreas()
    {
        $areas = Area::withCount('tables')
            ->orderBy('sort_order')
            ->orderBy('id')
            ->get();

        return response()->json([
            'success' => true,
            'areas' => $areas
        ]);
    }

    public function addArea(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'code' => 'nullable|string|max:50|unique:areas,code',
            'sort_order' => 'nullable|integer'
        ]);

        $code = $request->code ?: Str::slug($request->name, '_');
        $baseCode = $code;
        $counter = 1;
        while (Area::where('code', $code)->exists()) {
            $code = $baseCode . '_' . $counter++;
        }

        $area = Area::create([
            'name' => $request->name,
            'code' => $code,
            'sort_order' => $request->sort_order ?: (Area::max('sort_order') + 1)
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm khu vực mới!',
            'area' => $area->loadCount('tables')
        ]);
    }

    public function updateArea(Request $request, $id)
    {
        $area = Area::findOrFail($id);
        $request->validate([
            'name' => 'required|string|max:100',
            'code' => 'nullable|string|max:50|unique:areas,code,' . $id,
            'sort_order' => 'nullable|integer'
        ]);

        $area->update([
            'name' => $request->name,
            'code' => $request->code ?: $area->code,
            'sort_order' => $request->sort_order !== null ? $request->sort_order : $area->sort_order
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật khu vực!',
            'area' => $area->fresh()->loadCount('tables')
        ]);
    }

    public function deleteArea($id)
    {
        $area = Area::withCount('tables')->findOrFail($id);
        if ($area->tables_count > 0) {
            return response()->json([
                'success' => false,
                'message' => "Khu vực này đang có {$area->tables_count} phòng/bàn. Hãy chuyển hoặc xóa các bàn trước."
            ], 422);
        }

        $area->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa khu vực!'
        ]);
    }

    /**
     * Quản lý Ca làm việc nhân viên (Shifts)
     */
    public function getShifts()
    {
        $shifts = Shift::orderBy('sort_order')->orderBy('id')->get();
        return response()->json([
            'success' => true,
            'shifts' => $shifts
        ]);
    }

    public function addShift(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'code' => 'nullable|string|max:50|unique:shifts,code',
            'start_time' => 'required|string|max:10',
            'end_time' => 'required|string|max:10',
            'description' => 'nullable|string|max:255',
            'is_active' => 'nullable|boolean',
            'sort_order' => 'nullable|integer',
        ]);

        $rawCode = trim((string) $request->input('code', ''));
        $code = $rawCode !== '' ? Str::upper(Str::slug($rawCode, '_')) : Str::upper(Str::slug($request->name, '_'));
        if ($code === '') {
            $code = 'CA_' . time();
        }
        $baseCode = $code;
        $counter = 1;
        while (Shift::where('code', $code)->exists()) {
            $code = $baseCode . '_' . $counter++;
        }

        $shift = Shift::create([
            'name' => trim($request->name),
            'code' => $code,
            'start_time' => trim($request->start_time),
            'end_time' => trim($request->end_time),
            'description' => $request->input('description', ''),
            'is_active' => $request->has('is_active') ? (bool)$request->is_active : true,
            'sort_order' => $request->sort_order !== null ? (int)$request->sort_order : ((int)Shift::max('sort_order') + 1),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm ca làm việc mới!',
            'shift' => $shift
        ]);
    }

    public function updateShift(Request $request, $id)
    {
        $shift = Shift::findOrFail($id);
        $request->validate([
            'name' => 'required|string|max:100',
            'code' => 'nullable|string|max:50|unique:shifts,code,' . $id,
            'start_time' => 'required|string|max:10',
            'end_time' => 'required|string|max:10',
            'description' => 'nullable|string|max:255',
            'is_active' => 'nullable|boolean',
            'sort_order' => 'nullable|integer',
        ]);

        $oldLabel = "{$shift->name} ({$shift->start_time} - {$shift->end_time})";
        $oldName = $shift->name;

        $rawCode = trim((string) $request->input('code', ''));
        $nextCode = $rawCode !== '' ? Str::upper(Str::slug($rawCode, '_')) : $shift->code;

        $shift->update([
            'name' => trim($request->name),
            'code' => $nextCode,
            'start_time' => trim($request->start_time),
            'end_time' => trim($request->end_time),
            'description' => $request->input('description', ''),
            'is_active' => $request->has('is_active') ? (bool)$request->is_active : $shift->is_active,
            'sort_order' => $request->sort_order !== null ? (int)$request->sort_order : $shift->sort_order,
        ]);

        $newLabel = "{$shift->name} ({$shift->start_time} - {$shift->end_time})";
        if ($oldLabel !== $newLabel) {
            User::where('shift', $oldLabel)->orWhere('shift', $oldName)->update(['shift' => $newLabel]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật ca làm việc!',
            'shift' => $shift->fresh()
        ]);
    }

    public function deleteShift($id)
    {
        $shift = Shift::findOrFail($id);
        $shift->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa ca làm việc!'
        ]);
    }

    /**
     * Quản lý Lên Lịch Làm Việc Cho Nhân Viên (Staff Schedules)
     */
    public function getSchedules(Request $request)
    {
        $query = StaffSchedule::with(['user:id,name,username,role,shift,is_active', 'shift:id,name,code,start_time,end_time'])
            ->orderBy('work_date')
            ->orderBy('start_time')
            ->orderBy('id');

        if ($request->filled('start_date') && $request->filled('end_date')) {
            $query->whereBetween('work_date', [$request->start_date, $request->end_date]);
        } elseif ($request->filled('work_date')) {
            $query->where('work_date', $request->work_date);
        }

        if ($request->filled('user_id') && $request->user_id !== 'all') {
            $query->where('user_id', (int)$request->user_id);
        }
        if ($request->filled('shift_id') && $request->shift_id !== 'all') {
            $query->where('shift_id', (int)$request->shift_id);
        }
        if ($request->filled('status') && $request->status !== 'all') {
            $query->where('status', $request->status);
        }

        return response()->json([
            'success' => true,
            'schedules' => $query->get()
        ]);
    }

    public function addSchedule(Request $request)
    {
        $request->validate([
            'user_id' => 'nullable|integer|exists:users,id',
            'user_ids' => 'nullable|array',
            'user_ids.*' => 'integer|exists:users,id',
            'shift_id' => 'nullable|integer|exists:shifts,id',
            'work_date' => 'nullable|date',
            'work_dates' => 'nullable|array',
            'work_dates.*' => 'date',
            'shift_name' => 'nullable|string|max:100',
            'start_time' => 'nullable|string|max:10',
            'end_time' => 'nullable|string|max:10',
            'status' => 'nullable|in:scheduled,completed,absent',
            'note' => 'nullable|string|max:255',
        ]);

        $userIds = $request->input('user_ids', []);
        if (empty($userIds) && $request->filled('user_id')) {
            $userIds = [(int)$request->user_id];
        }
        $userIds = array_values(array_unique(array_map('intval', $userIds)));
        if (empty($userIds)) {
            return response()->json(['success' => false, 'message' => 'Vui lòng chọn ít nhất một nhân viên!'], 422);
        }

        $dates = $request->input('work_dates', []);
        if (empty($dates) && $request->filled('work_date')) {
            $dates = [$request->work_date];
        }
        $dates = array_values(array_unique(array_filter($dates)));
        if (empty($dates)) {
            return response()->json(['success' => false, 'message' => 'Vui lòng chọn ít nhất một ngày làm việc!'], 422);
        }

        $shift = $request->filled('shift_id') ? Shift::find($request->shift_id) : null;
        $shiftName = trim((string)($request->input('shift_name') ?: ($shift ? $shift->name : 'Ca làm việc')));
        $startTime = trim((string)($request->input('start_time') ?: ($shift ? $shift->start_time : '07:00')));
        $endTime = trim((string)($request->input('end_time') ?: ($shift ? $shift->end_time : '15:00')));
        $status = $request->input('status', 'scheduled');
        $note = $request->input('note', '');

        $created = [];
        $skipped = 0;

        DB::beginTransaction();
        try {
            foreach ($userIds as $uid) {
                foreach ($dates as $d) {
                    $dupQuery = StaffSchedule::where('user_id', $uid)
                        ->where('work_date', $d);
                    if ($shift) {
                        $dupQuery->where(function ($q) use ($shift, $shiftName, $startTime) {
                            $q->where('shift_id', $shift->id)
                              ->orWhere(function ($q2) use ($shiftName, $startTime) {
                                  $q2->where('shift_name', $shiftName)->where('start_time', $startTime);
                              });
                        });
                    } else {
                        $dupQuery->where('shift_name', $shiftName)->where('start_time', $startTime);
                    }

                    if ($dupQuery->exists()) {
                        $skipped++;
                        continue;
                    }

                    $item = StaffSchedule::create([
                        'user_id' => $uid,
                        'shift_id' => $shift ? $shift->id : null,
                        'work_date' => $d,
                        'shift_name' => $shiftName,
                        'start_time' => $startTime,
                        'end_time' => $endTime,
                        'status' => $status,
                        'note' => $note,
                    ]);
                    $created[] = $item->load(['user:id,name,username,role,shift,is_active', 'shift:id,name,code,start_time,end_time']);
                }
            }
            DB::commit();
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi lên lịch nhân viên: ' . $e->getMessage()
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => count($created) > 0
                ? 'Đã xếp ' . count($created) . ' lịch làm việc!'
                : 'Lịch làm việc đã tồn tại.',
            'created_count' => count($created),
            'skipped_count' => $skipped,
            'schedules' => $created,
            'schedule' => $created[0] ?? null,
        ]);
    }

    public function updateSchedule(Request $request, $id)
    {
        $schedule = StaffSchedule::findOrFail($id);
        $request->validate([
            'user_id' => 'required|integer|exists:users,id',
            'shift_id' => 'nullable|integer|exists:shifts,id',
            'work_date' => 'required|date',
            'shift_name' => 'nullable|string|max:100',
            'start_time' => 'nullable|string|max:10',
            'end_time' => 'nullable|string|max:10',
            'status' => 'nullable|in:scheduled,completed,absent',
            'note' => 'nullable|string|max:255',
        ]);

        $shift = $request->filled('shift_id') ? Shift::find($request->shift_id) : null;
        $shiftName = trim((string)($request->input('shift_name') ?: ($shift ? $shift->name : $schedule->shift_name)));
        $startTime = trim((string)($request->input('start_time') ?: ($shift ? $shift->start_time : $schedule->start_time)));
        $endTime = trim((string)($request->input('end_time') ?: ($shift ? $shift->end_time : $schedule->end_time)));

        $schedule->update([
            'user_id' => (int)$request->user_id,
            'shift_id' => $shift ? $shift->id : $request->input('shift_id'),
            'work_date' => $request->work_date,
            'shift_name' => $shiftName,
            'start_time' => $startTime,
            'end_time' => $endTime,
            'status' => $request->input('status', $schedule->status),
            'note' => $request->input('note', ''),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật lịch làm việc!',
            'schedule' => $schedule->fresh()->load(['user:id,name,username,role,shift,is_active', 'shift:id,name,code,start_time,end_time'])
        ]);
    }

    public function deleteSchedule($id)
    {
        $schedule = StaffSchedule::findOrFail($id);
        $schedule->delete();
        return response()->json([
            'success' => true,
            'message' => 'Đã xóa lịch làm việc!'
        ]);
    }

    public function copyPreviousWeekSchedules(Request $request)
    {
        $request->validate([
            'target_week_start' => 'required|date', // YYYY-MM-DD (Monday of target week)
        ]);

        $targetStart = Carbon::parse($request->target_week_start)->startOfDay();
        $prevStart = $targetStart->copy()->subDays(7);
        $prevEnd = $targetStart->copy()->subDays(1);

        $prevSchedules = StaffSchedule::whereBetween('work_date', [
            $prevStart->toDateString(),
            $prevEnd->toDateString(),
        ])->get();

        if ($prevSchedules->isEmpty()) {
            return response()->json([
                'success' => false,
                'message' => 'Tuần trước chưa có lịch làm việc nào để sao chép!'
            ], 422);
        }

        $copied = [];
        DB::beginTransaction();
        try {
            foreach ($prevSchedules as $ps) {
                $newDate = Carbon::parse($ps->work_date)->addDays(7)->toDateString();
                $exists = StaffSchedule::where('user_id', $ps->user_id)
                    ->where('work_date', $newDate)
                    ->where('shift_name', $ps->shift_name)
                    ->where('start_time', $ps->start_time)
                    ->exists();
                if ($exists) continue;

                $item = StaffSchedule::create([
                    'user_id' => $ps->user_id,
                    'shift_id' => $ps->shift_id,
                    'work_date' => $newDate,
                    'shift_name' => $ps->shift_name,
                    'start_time' => $ps->start_time,
                    'end_time' => $ps->end_time,
                    'status' => 'scheduled',
                    'note' => $ps->note,
                ]);
                $copied[] = $item->load(['user:id,name,username,role,shift,is_active', 'shift:id,name,code,start_time,end_time']);
            }
            DB::commit();
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi sao chép lịch tuần trước: ' . $e->getMessage()
            ], 500);
        }

        return response()->json([
            'success' => true,
            'message' => 'Đã sao chép ' . count($copied) . ' ca làm từ tuần trước!',
            'copied_count' => count($copied),
            'schedules' => $copied,
        ]);
    }

    /**
     * Quản lý Khuyến Mãi (Admin)
     */
    public function getPromotions()
    {
        $promotions = Promotion::orderBy('id', 'desc')->get();
        return response()->json([
            'success' => true,
            'promotions' => $promotions
        ]);
    }

    public function addPromotion(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:150',
            'type' => 'required|string',
            'discount_value' => 'required|numeric|min:0',
            'min_order' => 'nullable|numeric|min:0',
        ]);

        $lastPromo = Promotion::orderBy('id', 'desc')->first();
        $nextNum = $lastPromo ? ($lastPromo->id + 1) : 1;
        $autoCode = 'KM' . str_pad($nextNum, 6, '0', STR_PAD_LEFT);

        $promotion = Promotion::create([
            'code' => $request->input('code') ?: $autoCode,
            'name' => $request->name,
            'type' => $request->type,
            'discount_value' => $request->discount_value,
            'min_order' => $request->input('min_order', 0),
            'from_date' => $request->input('from_date', date('d/m/Y')),
            'to_date' => $request->input('to_date', '31/12/2026'),
            'is_active' => $request->input('is_active', true),
            'budget_used' => 0,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Đã thêm chương trình khuyến mãi!',
            'promotion' => $promotion
        ]);
    }

    public function updatePromotion(Request $request, $id)
    {
        $promo = Promotion::findOrFail($id);
        $promo->update($request->only([
            'name', 'type', 'discount_value', 'min_order',
            'from_date', 'to_date', 'is_active', 'budget_used'
        ]));

        return response()->json([
            'success' => true,
            'message' => 'Đã cập nhật chương trình khuyến mãi!',
            'promotion' => $promo
        ]);
    }

    public function deletePromotion($id)
    {
        $promo = Promotion::findOrFail($id);
        $promo->delete();

        return response()->json([
            'success' => true,
            'message' => 'Đã xóa chương trình khuyến mãi!'
        ]);
    }

    /**
     * Báo cáo chi tiết: Báo cáo cuối ngày, Bán hàng, Hàng hóa
     */
    public function getReports(Request $request)
    {
        $type = $request->input('type', 'sales'); // 'end_of_day', 'sales', 'goods'
        $date = $request->input('date'); // YYYY-MM-DD
        $search = $request->input('search');
        $status = $request->input('status'); // all, paid, active
        $fromTime = trim($request->input('from_time') ?: '00:00');
        $toTime = trim($request->input('to_time') ?: '23:59');
        $fromTimeFormatted = strlen($fromTime) === 5 ? "{$fromTime}:00" : $fromTime;
        $toTimeFormatted = strlen($toTime) === 5 ? "{$toTime}:59" : $toTime;

        $query = Order::with(['items.product.category', 'table.area', 'customer', 'promotion']);

        if ($date) {
            $fromDateTime = "{$date} {$fromTimeFormatted}";
            $toDateTime = "{$date} {$toTimeFormatted}";
            $query->whereBetween('created_at', [$fromDateTime, $toDateTime]);
        }

        if ($search) {
            $query->where(function ($q) use ($search) {
                $q->where('order_code', 'like', "%{$search}%")
                  ->orWhereHas('customer', function ($cq) use ($search) {
                      $cq->where('name', 'like', "%{$search}%")
                         ->orWhere('phone', 'like', "%{$search}%");
                  })
                  ->orWhereHas('table', function ($tq) use ($search) {
                      $tq->where('name', 'like', "%{$search}%");
                  });
            });
        }

        if ($status && $status !== 'all') {
            $query->where('status', $status);
        }

        $orders = $query->orderBy('id', 'desc')->get();

        // Nếu ngày được chọn chưa có đơn nào, lấy thêm đơn hôm nay hoặc đơn gần nhất để báo cáo luôn có dữ liệu thật
        if ($orders->isEmpty() && !$date) {
            $orders = Order::with(['items.product.category', 'table.area', 'customer', 'promotion'])
                ->orderBy('id', 'desc')
                ->limit(20)
                ->get();
        }

        // Calculate summary statistics
        $totalRevenue = 0;
        $totalItems = 0;
        $totalDiscount = 0;
        $totalVat = 0;
        $totalPaid = 0;
        $paymentMethods = [
            'cash' => 0,
            'qr_banking' => 0,
            'card' => 0,
            'other' => 0,
        ];

        // Format orders for report
        $formattedOrders = [];
        $goodsMap = [];

        foreach ($orders as $order) {
            $itemCount = $order->items ? $order->items->sum('quantity') : 0;
            $rev = (float)$order->total_amount;
            if ($rev == 0 && $order->subtotal > 0) {
                $rev = (float)$order->subtotal;
            }
            $totalRevenue += $rev;
            $totalItems += (int)$itemCount;
            $totalDiscount += (float)($order->discount_amount + $order->promotion_discount_amount);
            $totalVat += (float)$order->vat_amount;
            $totalPaid += (float)($order->paid_amount ?: $rev);

            $pm = $order->payment_method ?: 'cash';
            if (isset($paymentMethods[$pm])) {
                $paymentMethods[$pm] += $rev;
            } else {
                $paymentMethods['other'] += $rev;
            }

            $created = $order->created_at ? $order->created_at->copy()->timezone('Asia/Ho_Chi_Minh') : \Carbon\Carbon::now('Asia/Ho_Chi_Minh');

            $orderRow = [
                'id' => $order->id,
                'order_code' => $order->order_code ?: ('ORD-' . str_pad($order->id, 5, '0', STR_PAD_LEFT)),
                'created_at' => $created->format('d/m/Y H:i'),
                'created_time' => $created->format('H:i'),
                'table_name' => $order->table ? $order->table->name : 'Mang về',
                'area_name' => ($order->table && $order->table->area) ? $order->table->area->name : 'Sảnh chính',
                'customer_name' => $order->customer ? $order->customer->name : 'Khách lẻ',
                'customer_phone' => $order->customer ? $order->customer->phone : '',
                'cashier_name' => $order->cashier_name ?: 'Thu Hằng',
                'shift' => $order->shift ?: 'Toàn ca (Quản lý nhà hàng)',
                'total_items_count' => (int)$itemCount,
                'subtotal' => (float)$order->subtotal,
                'other_fee' => (float)($order->surcharge_amount ?? 0),
                'vat_amount' => (float)$order->vat_amount,
                'discount_amount' => (float)($order->discount_amount + $order->promotion_discount_amount),
                'total_amount' => $rev,
                'paid_amount' => (float)($order->paid_amount ?: $rev),
                'payment_method' => $order->payment_method ?: 'cash',
                'status' => $order->status,
                'items' => $order->items ? $order->items->map(function ($it) {
                    return [
                        'id' => $it->id,
                        'product_id' => $it->product_id,
                        'product_name' => $it->product_name,
                        'product_code' => ($it->product && $it->product->code) ? $it->product->code : ('MON' . str_pad($it->product_id ?: $it->id, 3, '0', STR_PAD_LEFT)),
                        'category_name' => ($it->product && $it->product->category) ? $it->product->category->name : 'Món ăn',
                        'quantity' => (int)$it->quantity,
                        'price' => (float)$it->price,
                        'subtotal' => (float)$it->subtotal,
                        'unit' => ($it->product && $it->product->unit) ? $it->product->unit : 'phần',
                    ];
                }) : []
            ];

            $formattedOrders[] = $orderRow;

            // Aggregate goods
            foreach ($orderRow['items'] as $item) {
                $pName = $item['product_name'];
                if (!isset($goodsMap[$pName])) {
                    $goodsMap[$pName] = [
                        'product_code' => $item['product_code'],
                        'product_name' => $pName,
                        'category_name' => $item['category_name'],
                        'unit' => $item['unit'],
                        'quantity' => 0,
                        'price' => $item['price'],
                        'revenue' => 0,
                    ];
                }
                $goodsMap[$pName]['quantity'] += $item['quantity'];
                $goodsMap[$pName]['revenue'] += $item['subtotal'];
            }
        }

        // Calculate goods share percentage
        $goodsList = array_values($goodsMap);
        usort($goodsList, function ($a, $b) {
            return $b['quantity'] <=> $a['quantity'];
        });

        foreach ($goodsList as &$g) {
            $g['percentage'] = $totalRevenue > 0 ? round(($g['revenue'] / $totalRevenue) * 100, 1) : 0;
        }

        // 4. Hạch toán số liệu Thu / Chi trong Sổ Quỹ có ghi nhận vào Kết quả kinh doanh
        $reportDate = $date ?: Carbon::today()->format('Y-m-d');
        $cashExpenseQuery = CashTransaction::where('type', 'payment')
            ->where('is_business_result', true)
            ->whereBetween('transacted_at', ["{$reportDate} 00:00:00", "{$reportDate} 23:59:59"]);
        $cashIncomeQuery = CashTransaction::where('type', 'receipt')
            ->where('is_business_result', true)
            ->whereBetween('transacted_at', ["{$reportDate} 00:00:00", "{$reportDate} 23:59:59"]);

        $operatingExpenses = (float)$cashExpenseQuery->sum('amount');
        $otherIncome = (float)$cashIncomeQuery->sum('amount');
        $netProfit = $totalRevenue + $otherIncome - $operatingExpenses;

        // 5. Thống kê chi tiết món bị hủy trong ngày / khung giờ
        $cancelledQuery = OrderItem::leftJoin('orders', 'order_items.order_id', '=', 'orders.id')
            ->leftJoin('dining_tables', 'orders.table_id', '=', 'dining_tables.id')
            ->leftJoin('products', 'order_items.product_id', '=', 'products.id')
            ->where(function ($q) {
                $q->where('order_items.status', 'cancelled')
                  ->orWhere('orders.status', 'cancelled');
            })
            ->whereBetween('order_items.updated_at', ["{$reportDate} {$fromTimeFormatted}", "{$reportDate} {$toTimeFormatted}"]);

        if ($search) {
            $cancelledQuery->where(function ($q) use ($search) {
                $q->where('order_items.product_name', 'like', "%{$search}%")
                  ->orWhere('orders.order_code', 'like', "%{$search}%")
                  ->orWhere('dining_tables.name', 'like', "%{$search}%");
            });
        }

        $cancelledItems = $cancelledQuery->select(
            'order_items.id',
            'order_items.product_id',
            'order_items.product_name',
            DB::raw("COALESCE(products.code, CONCAT('MON', LPAD(COALESCE(order_items.product_id, order_items.id), 3, '0'))) as product_code"),
            'order_items.quantity',
            'order_items.price',
            'order_items.subtotal',
            'order_items.note as cancel_reason',
            'order_items.updated_at as cancelled_at',
            'orders.order_code',
            'orders.cashier_name',
            'dining_tables.name as table_name'
        )->orderByDesc('order_items.updated_at')->get()->map(function ($row) {
            $row->cancelled_at_formatted = $row->cancelled_at
                ? Carbon::parse($row->cancelled_at)->timezone('Asia/Ho_Chi_Minh')->format('H:i d/m/Y')
                : '';
            return $row;
        });

        return response()->json([
            'success' => true,
            'report_type' => $type,
            'date' => $reportDate,
            'orders' => $formattedOrders,
            'goods' => $goodsList,
            'cancelled_items' => $cancelledItems,
            'summary' => [
                'total_orders' => count($formattedOrders),
                'total_revenue' => $totalRevenue,
                'total_items' => $totalItems,
                'total_discount' => $totalDiscount,
                'total_vat' => $totalVat,
                'total_paid' => $totalPaid,
                'payment_breakdown' => $paymentMethods,
                'operating_expenses' => $operatingExpenses,
                'other_income' => $otherIncome,
                'net_profit' => $netProfit,
                'cancelled_count' => $cancelledItems->count(),
                'cancelled_qty' => (int)$cancelledItems->sum('quantity'),
                'cancelled_value' => (float)$cancelledItems->sum('subtotal'),
                'branch_name' => 'QUÁN TRÀ',
                'branch_address' => '103 Trần Hưng Đạo, Đặc khu Phú Quốc, Tỉnh An Giang',
            ]
        ]);
    }

    /**
     * Lấy danh sách phiếu thu / phiếu chi trong Sổ quỹ
     */
    public function getCashTransactions(Request $request)
    {
        $result = $this->cashBookService->getTransactionsSummary($request->all());
        return response()->json(array_merge(['success' => true], $result));
    }

    /**
     * Tạo phiếu thu / phiếu chi mới
     */
    public function createCashTransaction(Request $request)
    {
        $request->validate([
            'type' => 'required|in:receipt,payment',
            'payment_method' => 'required|in:cash,bank',
            'category' => 'required|string',
            'amount' => 'required|numeric|min:0',
        ]);

        $transaction = $this->cashBookService->createTransaction($request->all());

        return response()->json([
            'success' => true,
            'message' => 'Lập ' . ($transaction->type === 'receipt' ? 'phiếu thu' : 'phiếu chi') . ' thành công!',
            'transaction' => $transaction
        ]);
    }

    /**
     * Xóa phiếu thu / chi
     */
    public function deleteCashTransaction($id)
    {
        $item = CashTransaction::findOrFail($id);
        $code = $item->code;
        $this->cashBookService->deleteTransaction((int)$id);

        return response()->json([
            'success' => true,
            'message' => "Đã xóa phiếu {$code} thành công!"
        ]);
    }

    /**
     * Danh sách tài khoản ngân hàng của quán
     */
    public function getBankAccounts()
    {
        try {
            $accounts = BankAccount::orderBy('is_default', 'desc')
                ->orderBy('id', 'desc')
                ->get();

            return response()->json([
                'success' => true,
                'bank_accounts' => $accounts
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động (Vui lòng bật MySQL trong XAMPP).',
                'bank_accounts' => []
            ], 200);
        }
    }

    /**
     * Lấy tài khoản ngân hàng mặc định đang áp dụng (dùng cho POS VietQR)
     */
    public function getDefaultBankAccount()
    {
        try {
            $account = BankAccount::where('is_default', true)->where('is_active', true)->first();
            if (!$account) {
                $account = BankAccount::where('is_active', true)->first();
            }

            return response()->json([
                'success' => true,
                'bank_account' => $account
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động.',
                'bank_account' => null
            ], 200);
        }
    }

    /**
     * Thêm tài khoản ngân hàng mới
     */
    public function createBankAccount(Request $request)
    {
        $request->validate([
            'bank_name' => 'required|string|max:191',
            'bank_code' => 'required|string|max:50',
            'bin' => 'required|string|max:20',
            'account_number' => 'required|string|max:50',
            'account_name' => 'required|string|max:191',
        ]);

        try {
            $isDefault = filter_var($request->input('is_default', false), FILTER_VALIDATE_BOOLEAN);

            // Nếu đặt làm mặc định hoặc hệ thống chưa có tài khoản mặc định nào
            $hasAnyDefault = BankAccount::where('is_default', true)->exists();
            if ($isDefault || !$hasAnyDefault) {
                BankAccount::query()->update(['is_default' => false]);
                $isDefault = true;
            }

            $account = BankAccount::create([
                'bank_name' => trim($request->input('bank_name')),
                'bank_code' => strtoupper(trim($request->input('bank_code'))),
                'bin' => trim($request->input('bin')),
                'account_number' => trim($request->input('account_number')),
                'account_name' => strtoupper(trim($request->input('account_name'))),
                'branch' => $request->input('branch'),
                'is_default' => $isDefault,
                'is_active' => filter_var($request->input('is_active', true), FILTER_VALIDATE_BOOLEAN),
                'qr_template' => $request->input('qr_template', 'compact2'),
                'notes' => $request->input('notes'),
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Đã thêm tài khoản ngân hàng thành công!',
                'bank_account' => $account
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động (Vui lòng bật MySQL trong XAMPP).'
            ], 503);
        }
    }

    /**
     * Cập nhật thông tin tài khoản ngân hàng
     */
    public function updateBankAccount(Request $request, $id)
    {
        $request->validate([
            'bank_name' => 'required|string|max:191',
            'bank_code' => 'required|string|max:50',
            'bin' => 'required|string|max:20',
            'account_number' => 'required|string|max:50',
            'account_name' => 'required|string|max:191',
        ]);

        try {
            $account = BankAccount::findOrFail($id);
            $isDefault = filter_var($request->input('is_default', $account->is_default), FILTER_VALIDATE_BOOLEAN);

            if ($isDefault && !$account->is_default) {
                BankAccount::where('id', '!=', $id)->update(['is_default' => false]);
            }

            $account->update([
                'bank_name' => trim($request->input('bank_name')),
                'bank_code' => strtoupper(trim($request->input('bank_code'))),
                'bin' => trim($request->input('bin')),
                'account_number' => trim($request->input('account_number')),
                'account_name' => strtoupper(trim($request->input('account_name'))),
                'branch' => $request->input('branch'),
                'is_default' => $isDefault,
                'is_active' => filter_var($request->input('is_active', $account->is_active), FILTER_VALIDATE_BOOLEAN),
                'qr_template' => $request->input('qr_template', $account->qr_template ?: 'compact2'),
                'notes' => $request->input('notes'),
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Đã cập nhật thông tin tài khoản ngân hàng!',
                'bank_account' => $account
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động (Vui lòng bật MySQL trong XAMPP).'
            ], 503);
        }
    }

    /**
     * Đặt tài khoản làm mặc định nhận tiền VietQR
     */
    public function setDefaultBankAccount($id)
    {
        try {
            $account = BankAccount::findOrFail($id);

            BankAccount::query()->update(['is_default' => false]);
            $account->update(['is_default' => true, 'is_active' => true]);

            return response()->json([
                'success' => true,
                'message' => "Đã đặt tài khoản {$account->bank_code} - {$account->account_number} làm mặc định nhận thanh toán QR!",
                'bank_account' => $account
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động (Vui lòng bật MySQL trong XAMPP).'
            ], 503);
        }
    }

    /**
     * Xóa tài khoản ngân hàng
     */
    public function deleteBankAccount($id)
    {
        try {
            $account = BankAccount::findOrFail($id);
            $wasDefault = $account->is_default;
            $name = "{$account->bank_code} - {$account->account_number}";

            $account->delete();

            if ($wasDefault) {
                $fallback = BankAccount::where('is_active', true)->first();
                if ($fallback) {
                    $fallback->update(['is_default' => true]);
                }
            }

            return response()->json([
                'success' => true,
                'message' => "Đã xóa tài khoản ngân hàng {$name} thành công!"
            ]);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'is_db_offline' => true,
                'message' => 'Cơ sở dữ liệu MySQL chưa khởi động (Vui lòng bật MySQL trong XAMPP).'
            ], 503);
        }
    }

    /**
     * Lấy danh sách các bản sao lưu CSDL
     */
    public function getBackups()
    {
        try {
            \App\Services\BackupService::checkAndRunDailyAutoBackup();
            $data = \App\Services\BackupService::getBackups();
            return response()->json($data);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi lấy danh sách sao lưu: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Tạo bản sao lưu CSDL ngay lập tức (1-click manual backup)
     */
    public function createBackup(Request $request)
    {
        try {
            $type = $request->input('type', 'manual');
            $result = \App\Services\BackupService::createBackup($type);
            return response()->json($result);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi tạo bản sao lưu: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Tải tệp sao lưu .sql về máy
     */
    public function downloadBackup($filename)
    {
        $path = \App\Services\BackupService::getBackupFilePath($filename);
        if (!$path || !file_exists($path)) {
            return response()->json([
                'success' => false,
                'message' => 'Tệp sao lưu không tồn tại hoặc đã bị xóa!'
            ], 404);
        }

        return response()->download($path, $filename, [
            'Content-Type' => 'application/sql',
        ]);
    }

    /**
     * Xóa một bản sao lưu CSDL
     */
    public function deleteBackup($filename)
    {
        try {
            $deleted = \App\Services\BackupService::deleteBackup($filename);
            if ($deleted) {
                return response()->json([
                    'success' => true,
                    'message' => "Đã xóa bản sao lưu {$filename} thành công!"
                ]);
            }
            return response()->json([
                'success' => false,
                'message' => 'Không tìm thấy tệp sao lưu cần xóa.'
            ], 404);
        } catch (\Throwable $e) {
            return response()->json([
                'success' => false,
                'message' => 'Lỗi khi xóa bản sao lưu: ' . $e->getMessage()
            ], 500);
        }
    }
}
