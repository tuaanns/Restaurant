import axios from 'axios';

// Tự động nhận diện IP máy chủ trong mạng LAN khi truy cập từ thiết bị khác (iPad, điện thoại, máy tính khác)
const host = typeof window !== 'undefined' && window.location.hostname ? window.location.hostname : 'localhost';
const API_ROOT = import.meta.env.VITE_API_URL || `http://${host}:8000/api`;
const API_BASE = `${API_ROOT}/pos`;

// Giới hạn thời gian chờ tối đa 8 giây để tránh timeout sớm khi máy chủ tải lần đầu
axios.defaults.timeout = 8000;

// Tự động gắn token vào header nếu có
axios.interceptors.request.use((config) => {
  const token = sessionStorage.getItem('pos_token') || localStorage.getItem('pos_token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Tự động xử lý khi tài khoản bị khóa, hết hạn hoặc phiên đăng nhập không hợp lệ (401)
let sessionExpiredDispatched = false;
axios.interceptors.response.use(
  (response) => response,
  (error) => {
    const status = error?.response?.status;
    const code = error?.response?.data?.code;
    const url = error?.config?.url || '';
    if (status === 403 && (code === 'ACCOUNT_EXPIRED' || code === 'ACCOUNT_LOCKED') && !url.includes('/auth/login')) {
      window.dispatchEvent(new CustomEvent('aura_account_blocked', { detail: error.response.data }));
    } else if (status === 401 && !url.includes('/auth/login') && !url.includes('/auth/logout')) {
      if (!sessionExpiredDispatched) {
        sessionExpiredDispatched = true;
        setTimeout(() => { sessionExpiredDispatched = false; }, 2000);
        window.dispatchEvent(new CustomEvent('aura_session_expired', { detail: error.response?.data || {} }));
      }
    }
    return Promise.reject(error);
  }
);

export const api = {
  checkHealth: async () => {
    const res = await axios.get(`${API_ROOT}/health`, { timeout: 3000 });
    return res.data;
  },
  // === XÁC THỰC & TÀI KHOẢN (AUTH) ===
  login: async (username, password, rememberMe = false) => {
    const trimmedUsername = (username || '').trim();
    try {
      const res = await axios.post(`${API_ROOT}/auth/login`, { username: trimmedUsername, password });
      if (res.data.token) {
        sessionStorage.setItem('pos_token', res.data.token);
        sessionStorage.setItem('pos_user', JSON.stringify(res.data.user));
        sessionStorage.removeItem('pos_offline_mode');
        if (rememberMe) {
          localStorage.setItem('pos_token', res.data.token);
          localStorage.setItem('pos_user', JSON.stringify(res.data.user));
        } else {
          localStorage.removeItem('pos_token');
          localStorage.removeItem('pos_user');
        }
      }
      return res.data;
    } catch (err) {
      const isTimeout = err.code === 'ECONNABORTED' || (err.message && err.message.toLowerCase().includes('timeout'));
      const isConnectionError = isTimeout || !err.response || err.code === 'ERR_NETWORK' || err.message === 'Network Error';

      // Chế độ Offline Fallback: Cho phép thu ngân / quản trị viên truy cập ngay cả khi máy chủ Backend chưa khởi động
      if (isConnectionError) {
        const u = trimmedUsername.toLowerCase();
        let fallbackUser = null;

        if (u === 'admin' && (password === 'admin123' || password === '123456' || password === 'admin')) {
          fallbackUser = {
            id: 1,
            name: 'Quản trị viên',
            username: 'admin',
            email: 'admin@aura.vn',
            role: 'admin',
            shift: 'Toàn ca (Quản lý nhà hàng)',
            phone: '0901.888.999',
            isOffline: true
          };
        } else if (u === 'thuhang' && (password === '123456' || password === 'thuhang')) {
          fallbackUser = {
            id: 2,
            name: 'Thu Hằng',
            username: 'thuhang',
            email: 'thuhang@aura.vn',
            role: 'cashier',
            shift: 'Ca sáng (07:00 - 15:00)',
            phone: '0912.345.678',
            isOffline: true
          };
        } else if (u === 'minhtri' && (password === '123456' || password === 'minhtri')) {
          fallbackUser = {
            id: 3,
            name: 'Minh Trí',
            username: 'minhtri',
            email: 'minhtri@aura.vn',
            role: 'cashier',
            shift: 'Ca chiều (15:00 - 23:00)',
            phone: '0987.654.321',
            isOffline: true
          };
        }

        if (fallbackUser) {
          sessionStorage.setItem('pos_token', `offline-token-${fallbackUser.username}`);
          sessionStorage.setItem('pos_user', JSON.stringify(fallbackUser));
          sessionStorage.setItem('pos_offline_mode', 'true');
          localStorage.removeItem('pos_token');
          localStorage.removeItem('pos_user');
          return { user: fallbackUser, token: `offline-token-${fallbackUser.username}`, isOffline: true };
        }

        const customErr = new Error(isTimeout ? 'ERR_SERVER_TIMEOUT' : 'ERR_SERVER_OFFLINE');
        customErr.code = isTimeout ? 'ECONNABORTED' : 'ERR_NETWORK';
        customErr.isOffline = true;
        customErr.isTimeout = isTimeout;
        throw customErr;
      }

      if (err.response && err.response.data) {
        const errorMsg = err.response.data.message || 'Đăng nhập không thành công';
        const apiErr = new Error(errorMsg);
        apiErr.response = err.response;
        throw apiErr;
      }
      throw err;
    }
  },

  logout: async () => {
    try {
      await axios.post(`${API_ROOT}/auth/logout`);
    } catch (e) {}
    sessionStorage.removeItem('pos_token');
    sessionStorage.removeItem('pos_user');
    localStorage.removeItem('pos_token');
    localStorage.removeItem('pos_user');
  },

  getMe: async () => {
    const res = await axios.get(`${API_ROOT}/auth/me`);
    return res.data;
  },

  getUsers: async () => {
    const res = await axios.get(`${API_ROOT}/auth/users`);
    return res.data;
  },

  createUser: async (userData) => {
    const res = await axios.post(`${API_ROOT}/auth/users`, userData);
    return res.data;
  },

  importUsers: async (users) => {
    const res = await axios.post(`${API_ROOT}/auth/users/import`, { users });
    return res.data;
  },

  updateUser: async (id, userData) => {
    const res = await axios.patch(`${API_ROOT}/auth/users/${id}`, userData);
    return res.data;
  },

  renewUser: async (id, years = 1) => {
    const res = await axios.post(`${API_ROOT}/auth/users/${id}/renew`, { years });
    return res.data;
  },

  deleteUser: async (id) => {
    const res = await axios.delete(`${API_ROOT}/auth/users/${id}`);
    return res.data;
  },

  // === QUẢN TRỊ ADMIN (STATS & MENU) ===
  getAdminStats: async () => {
    const res = await axios.get(`${API_ROOT}/admin/stats`);
    return res.data;
  },

  getReports: async (params = {}) => {
    const res = await axios.get(`${API_ROOT}/admin/reports`, { params });
    return res.data;
  },

  addProduct: async (productData) => {
    const res = await axios.post(`${API_ROOT}/admin/products`, productData);
    return res.data;
  },

  importProducts: async (products) => {
    const res = await axios.post(`${API_ROOT}/admin/products/import`, { products });
    return res.data;
  },

  updateProduct: async (productId, productData) => {
    const res = await axios.patch(`${API_ROOT}/admin/products/${productId}`, productData);
    return res.data;
  },

  deleteProduct: async (productId) => {
    const res = await axios.delete(`${API_ROOT}/admin/products/${productId}`);
    return res.data;
  },

  // Quản lý Nhóm Thực Đơn (Categories)
  getCategories: async () => {
    const res = await axios.get(`${API_ROOT}/admin/categories`);
    return res.data;
  },

  addCategory: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/categories`, data);
    return res.data;
  },

  updateCategory: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/categories/${id}`, data);
    return res.data;
  },

  deleteCategory: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/categories/${id}`);
    return res.data;
  },

  // Quản lý Khách Hàng (Admin)
  getAdminCustomers: async () => {
    const res = await axios.get(`${API_ROOT}/admin/customers`);
    return res.data;
  },

  addCustomer: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/customers`, data);
    return res.data;
  },

  importAdminCustomers: async (customers) => {
    const res = await axios.post(`${API_ROOT}/admin/customers/import`, { customers });
    return res.data;
  },

  updateCustomerInfo: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/customers/${id}`, data);
    return res.data;
  },

  deleteCustomer: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/customers/${id}`);
    return res.data;
  },

  // Quản lý Phòng/Bàn (Admin Tables)
  getAdminTables: async () => {
    const res = await axios.get(`${API_ROOT}/admin/tables`);
    return res.data;
  },

  addAdminTable: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/tables`, data);
    return res.data;
  },

  updateAdminTable: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/tables/${id}`, data);
    return res.data;
  },

  deleteAdminTable: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/tables/${id}`);
    return res.data;
  },

  importAdminTables: async (tables) => {
    const res = await axios.post(`${API_ROOT}/admin/tables/import`, { tables });
    return res.data;
  },

  // Quản lý Khu Vực (Admin Areas)
  getAdminAreas: async () => {
    const res = await axios.get(`${API_ROOT}/admin/areas`);
    return res.data;
  },

  addAdminArea: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/areas`, data);
    return res.data;
  },

  updateAdminArea: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/areas/${id}`, data);
    return res.data;
  },

  deleteAdminArea: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/areas/${id}`);
    return res.data;
  },

  // Quản lý Ca Làm Việc (Admin Shifts)
  getAdminShifts: async () => {
    const res = await axios.get(`${API_ROOT}/admin/shifts`);
    return res.data;
  },

  addAdminShift: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/shifts`, data);
    return res.data;
  },

  updateAdminShift: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/shifts/${id}`, data);
    return res.data;
  },

  deleteAdminShift: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/shifts/${id}`);
    return res.data;
  },

  // Quản lý Lên Lịch Nhân Viên (Staff Schedules)
  getAdminSchedules: async (params = {}) => {
    const res = await axios.get(`${API_ROOT}/admin/schedules`, { params });
    return res.data;
  },

  addAdminSchedule: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/schedules`, data);
    return res.data;
  },

  updateAdminSchedule: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/schedules/${id}`, data);
    return res.data;
  },

  deleteAdminSchedule: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/schedules/${id}`);
    return res.data;
  },

  copyPreviousWeekSchedules: async (targetWeekStart) => {
    const res = await axios.post(`${API_ROOT}/admin/schedules/copy-week`, { target_week_start: targetWeekStart });
    return res.data;
  },

  // Quản lý Khuyến Mãi (Admin Promotions)
  getAdminPromotions: async () => {
    const res = await axios.get(`${API_ROOT}/admin/promotions`);
    return res.data;
  },

  addAdminPromotion: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/promotions`, data);
    return res.data;
  },

  updateAdminPromotion: async (id, data) => {
    const res = await axios.patch(`${API_ROOT}/admin/promotions/${id}`, data);
    return res.data;
  },

  deleteAdminPromotion: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/promotions/${id}`);
    return res.data;
  },

  // === POS THU NGÂN ===
  // Lấy danh sách bàn, khu vực và thống kê
  getTables: async () => {
    try {
      const res = await axios.get(`${API_BASE}/tables`, { timeout: 4000 });
      return res.data;
    } catch (err) {
      console.warn('API error, returning local fallback data if necessary', err);
      throw err;
    }
  },

  // Lấy thực đơn món ăn
  getMenu: async () => {
    const res = await axios.get(`${API_BASE}/menu`);
    return res.data;
  },

  // Lấy danh sách khách hàng
  getCustomers: async () => {
    const res = await axios.get(`${API_BASE}/customers`);
    return res.data;
  },

  // Lấy chi tiết order của bàn
  getTableOrder: async (tableId) => {
    const res = await axios.get(`${API_BASE}/tables/${tableId}/order`);
    return res.data;
  },

  // Thêm món vào order
  addItem: async (orderId, data) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/items`, data);
    return res.data;
  },

  // Cập nhật số lượng / ghi chú của món
  updateItem: async (itemId, data) => {
    const res = await axios.patch(`${API_BASE}/items/${itemId}`, data);
    return res.data;
  },

  // Xóa món
  deleteItem: async (itemId) => {
    const res = await axios.delete(`${API_BASE}/items/${itemId}`);
    return res.data;
  },

  // Cập nhật khách hàng của order
  updateCustomer: async (orderId, customerId) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/customer`, { customer_id: customerId });
    return res.data;
  },

  // Lấy danh sách khuyến mãi đang chạy (POS)
  getPosPromotions: async () => {
    const res = await axios.get(`${API_BASE}/promotions`);
    return res.data;
  },

  // Áp dụng khuyến mãi vào order
  applyOrderPromotion: async (orderId, promotionId) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/promotion`, { promotion_id: promotionId });
    return res.data;
  },

  // Báo bếp (F10)
  sendToKitchen: async (orderId) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/send-kitchen`);
    return res.data;
  },

  // In tạm tính
  printPreBill: async (orderId) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/print-prebill`);
    return res.data;
  },

  // Thanh toán (F9)
  checkout: async (orderId, data) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/checkout`, data);
    return res.data;
  },

  // Chuyển bàn
  transferTable: async (fromTableId, toTableId) => {
    const res = await axios.post(`${API_BASE}/tables/transfer`, {
      from_table_id: fromTableId,
      to_table_id: toTableId,
    });
    return res.data;
  },

  // Tách đơn sang bàn khác
  splitOrder: async (fromTableId, toTableId, items) => {
    const res = await axios.post(`${API_BASE}/tables/split-order`, {
      from_table_id: fromTableId,
      to_table_id: toTableId,
      items: items,
    });
    return res.data;
  },

  // Khôi phục dữ liệu mẫu
  resetDemo: async () => {
    const res = await axios.post(`${API_BASE}/reset-demo`);
    return res.data;
  },

  // Huỷ toàn bộ order (xoá sạch món, reset bàn về empty)
  clearOrder: async (orderId) => {
    const res = await axios.post(`${API_BASE}/orders/${orderId}/clear`);
    return res.data;
  },

  // Quản lý Sổ Quỹ (Cash Transactions)
  getCashTransactions: async (params = {}) => {
    const res = await axios.get(`${API_ROOT}/admin/cash-transactions`, { params });
    return res.data;
  },

  createCashTransaction: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/cash-transactions`, data);
    return res.data;
  },

  deleteCashTransaction: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/cash-transactions/${id}`);
    return res.data;
  },

  // Quản lý Tài khoản ngân hàng (Bank Accounts & VietQR)
  getBankAccounts: async () => {
    const res = await axios.get(`${API_ROOT}/admin/bank-accounts`);
    return res.data;
  },

  createBankAccount: async (data) => {
    const res = await axios.post(`${API_ROOT}/admin/bank-accounts`, data);
    return res.data;
  },

  updateBankAccount: async (id, data) => {
    const res = await axios.put(`${API_ROOT}/admin/bank-accounts/${id}`, data);
    return res.data;
  },

  deleteBankAccount: async (id) => {
    const res = await axios.delete(`${API_ROOT}/admin/bank-accounts/${id}`);
    return res.data;
  },

  setDefaultBankAccount: async (id) => {
    const res = await axios.post(`${API_ROOT}/admin/bank-accounts/${id}/set-default`);
    return res.data;
  },

  getDefaultBankAccount: async () => {
    const res = await axios.get(`${API_BASE}/default-bank-account`);
    return res.data;
  },

  // Kiểm tra trạng thái đơn hàng (Tự động phát hiện thanh toán VietQR)
  checkOrderStatus: async (orderId) => {
    const res = await axios.get(`${API_BASE}/orders/${orderId}/status`);
    return res.data;
  },

  // Giả lập webhook nhận tiền thử nghiệm
  simulatePaymentWebhook: async (data) => {
    const res = await axios.post(`${API_ROOT}/payment/test-simulate`, data);
    return res.data;
  },

  // Đồng bộ sự kiện thời gian thực (Real-time Events)
  getLatestEvents: async (sinceId = 0) => {
    const res = await axios.get(`${API_BASE}/events/latest?since_id=${sinceId}`);
    return res.data;
  },

  getEventStreamUrl: (token) => {
    const host = typeof window !== 'undefined' && window.location.hostname ? window.location.hostname : 'localhost';
    const base = import.meta.env.VITE_API_URL || `http://${host}:8000/api`;
    return `${base}/pos/events/stream${token ? `?token=${encodeURIComponent(token)}` : ''}`;
  },

  // Quản lý Sao lưu CSDL (Database Backups)
  getBackups: async () => {
    const res = await axios.get(`${API_ROOT}/admin/backups`);
    return res.data;
  },

  createBackup: async (type = 'manual') => {
    const res = await axios.post(`${API_ROOT}/admin/backups/create`, { type });
    return res.data;
  },

  deleteBackup: async (filename) => {
    const res = await axios.delete(`${API_ROOT}/admin/backups/${encodeURIComponent(filename)}`);
    return res.data;
  },

  getBackupDownloadUrl: (filename) => {
    const host = typeof window !== 'undefined' && window.location.hostname ? window.location.hostname : 'localhost';
    const base = import.meta.env.VITE_API_URL || `http://${host}:8000/api`;
    return `${base}/admin/backups/${encodeURIComponent(filename)}/download`;
  }
};
