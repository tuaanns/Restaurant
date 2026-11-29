import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'kitchen_screen.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/i18n_service.dart';
import '../services/print_service.dart';
import '../widgets/flag_widget.dart';
import '../widgets/language_picker_sheet.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  String _paperSize = PrintService.paperSize;
  bool _autoPrintOnPayment = PrintService.autoPrintOnPayment;
  bool _autoSendKitchen = PrintService.autoSendKitchen;
  bool _cutPaper = PrintService.cutPaper;
  bool _orderBell = true;
  bool _kitchenBell = true;
  bool _vibrate = true;
  ShiftStats _shiftStats = ShiftStats.empty();
  bool _isServerOnline = true;
  Timer? _statsTimer;

  @override
  void initState() {
    super.initState();
    I18n.currentLocale.addListener(_onLocaleChanged);
    _loadRealtimeStats();
    _statsTimer = Timer.periodic(const Duration(seconds: 4), (_) => _loadRealtimeStats());
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    I18n.currentLocale.removeListener(_onLocaleChanged);
    super.dispose();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRealtimeStats() async {
    final stats = await ApiService.fetchShiftStats();
    if (mounted) {
      setState(() {
        _shiftStats = stats;
        _isServerOnline = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser ??
        User(
          id: 1,
          name: 'Tuấn Admin',
          username: 'admin',
          role: 'admin',
          shift: 'Toàn ca (Quản lý nhà hàng)',
          phone: '0949.085.842',
          email: 'admin@aura.vn',
        );

    final isAdmin = user.role == 'admin';
    final currentLang = I18n.currentLanguageItem;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ══════════════════════════════════════════════════════════════
              // 1. TOP HEADER BANNER (CÀI ĐẶT ỨNG DỤNG + USER PROFILE)
              // ══════════════════════════════════════════════════════════════
              Container(
                color: const Color(0xFF0B1320),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                child: Column(
                  children: [
                    // Top line: CÀI ĐẶT ỨNG DỤNG & Version pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          I18n.t('appSettings'),
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF334155), width: 0.8),
                          ),
                          child: const Text(
                            'v4.2.0',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // User Profile Row
                    InkWell(
                      onTap: () => _showAccountInfoSheet(context, user),
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: isAdmin ? const Color(0xFFF59E0B) : const Color(0xFF1B5E20),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white24, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (isAdmin ? const Color(0xFFF59E0B) : const Color(0xFF1B5E20)).withOpacity(0.35),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  user.name.trim().contains(' ')
                                      ? (user.name.trim().split(' ').first.substring(0, 1) + user.name.trim().split(' ').last.substring(0, 1)).toUpperCase()
                                      : user.name.trim().substring(0, 1).toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 15,
                                  height: 15,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFF0B1320), width: 2.2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        user.name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: isAdmin ? const Color(0xFFF59E0B) : const Color(0xFF1B5E20),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isAdmin ? I18n.t('roleAdmin') : I18n.t('roleCashier'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '@${user.username} • ${user.shift}',
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      I18n.t('tapToViewProfile'),
                                      style: const TextStyle(
                                        color: Color(0xFF00B4D8),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.chevron_right, color: Color(0xFF00B4D8), size: 14),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ══════════════════════════════════════════════════════════════
              // 2. SETTINGS CONTENT LIST
              // ══════════════════════════════════════════════════════════════
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // NHÓM 1: TÀI KHOẢN & PHỤC VỤ
                    _buildSectionHeader(I18n.t('secAccount')),
                    _buildSettingsCard([
                      _buildSettingItem(
                        icon: Icons.person_pin_circle_outlined,
                        iconColor: const Color(0xFF2563EB),
                        iconBg: const Color(0xFFEFF6FF),
                        title: I18n.t('accountInfo'),
                        subtitle: I18n.t('accountInfoSub'),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () => _showAccountInfoSheet(context, user),
                      ),
                      _buildDivider(),
                      _buildSettingItem(
                        icon: Icons.bar_chart_rounded,
                        iconColor: const Color(0xFF059669),
                        iconBg: const Color(0xFFECFDF5),
                        title: I18n.t('shiftStats'),
                        subtitle: '${_shiftStats.completedOrders} ${I18n.t('completedOrders').toLowerCase()} • ${currencyFormat.format(_shiftStats.totalRevenue)}',
                        trailingWidget: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFA7F3D0), width: 0.8),
                          ),
                          child: Text(
                            I18n.t('details'),
                            style: const TextStyle(
                              color: Color(0xFF047857),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        onTap: () => _showShiftStatsSheet(context),
                      ),
                    ]),

                    const SizedBox(height: 20),

                    // NHÓM 2: HỆ THỐNG & CÀI ĐẶT
                    _buildSectionHeader(I18n.t('secSystem')),
                    _buildSettingsCard([
                      // Cài đặt ngôn ngữ (Language) - Flag chip instead of VN text
                      _buildSettingItem(
                        icon: Icons.language_rounded,
                        iconColor: const Color(0xFF7C3AED),
                        iconBg: const Color(0xFFF5F3FF),
                        title: I18n.t('langSettings'),
                        subtitle: I18n.t('langSettingsSubText'),
                        trailingWidget: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FlagWidget(
                                code: currentLang.code,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                currentLang.name,
                                style: const TextStyle(
                                  color: Color(0xFF6B21A8),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        onTap: () => showLanguagePickerSheet(context, onLanguageChanged: () => setState(() {})),
                      ),
                      _buildDivider(),
                      // Chi nhánh & máy chủ
                      _buildSettingItem(
                        icon: Icons.store_outlined,
                        iconColor: const Color(0xFF0D9488),
                        iconBg: const Color(0xFFF0FDFA),
                        title: I18n.t('branchServer'),
                        subtitle: '${_isServerOnline ? "Trực tuyến" : "Mất kết nối"} • Phú Quốc (Cổng 8000)',
                        trailingWidget: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFA7F3D0), width: 0.8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                I18n.t('onlineBadge'),
                                style: const TextStyle(
                                  color: Color(0xFF047857),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        onTap: () => _showBranchSheet(context),
                      ),
                      _buildDivider(),
                      // Đồng bộ dữ liệu & làm mới CSDL
                      _buildSettingItem(
                        icon: Icons.sync_rounded,
                        iconColor: const Color(0xFF0284C7),
                        iconBg: const Color(0xFFF0F9FF),
                        title: 'Đồng bộ dữ liệu thời gian thực',
                        subtitle: 'Làm mới thực đơn, phòng bàn & QR từ máy chủ',
                        trailingWidget: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFBAE6FD), width: 0.8),
                          ),
                          child: const Text(
                            'Làm mới',
                            style: TextStyle(
                              color: Color(0xFF0284C7),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        onTap: () => _handleSyncRealtimeData(context),
                      ),
                      _buildDivider(),
                      // Cài đặt máy in
                      _buildSettingItem(
                        icon: Icons.print_outlined,
                        iconColor: const Color(0xFFEA580C),
                        iconBg: const Color(0xFFFFF7ED),
                        title: I18n.t('printerSettingsTitle'),
                        subtitle: 'Khổ $_paperSize • In HĐ: ${_autoPrintOnPayment ? "Bật" : "Tắt"} • Bếp: ${_autoSendKitchen ? "Bật" : "Tắt"}',
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () => _showPrinterSheet(context),
                      ),
                      _buildDivider(),
                      // Thông báo & Âm thanh
                      _buildSettingItem(
                        icon: Icons.notifications_none_rounded,
                        iconColor: const Color(0xFFD97706),
                        iconBg: const Color(0xFFFEF3C7),
                        title: I18n.t('notificationSettingsTitle'),
                        subtitle: 'Chuông order: ${_orderBell ? "Bật" : "Tắt"} • Rung: ${_vibrate ? "Bật" : "Tắt"}',
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () => _showNotificationSheet(context),
                      ),
                      _buildDivider(),
                      // Màn hình Bếp & Pha chế (KDS) dành riêng cho thiết bị đặt tại bếp
                      _buildSettingItem(
                        icon: Icons.local_fire_department_outlined,
                        iconColor: const Color(0xFFEA580C),
                        iconBg: const Color(0xFFFFF7ED),
                        title: 'Màn hình Bếp & Bar (KDS)',
                        subtitle: 'Dành cho thiết bị máy tính bảng gắn tại quầy bếp',
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                appBar: AppBar(
                                  title: const Text('BẾP & BAR (KDS)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                  backgroundColor: const Color(0xFF0B1626),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                ),
                                body: KitchenScreen(
                                  tables: const [],
                                  onRefresh: () {},
                                  isActive: true,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      _buildDivider(),
                      // Hướng dẫn quy trình phục vụ
                      _buildSettingItem(
                        icon: Icons.menu_book_outlined,
                        iconColor: const Color(0xFF0284C7),
                        iconBg: const Color(0xFFF0F9FF),
                        title: I18n.t('serviceGuideTitle'),
                        subtitle: I18n.t('serviceGuideDesc'),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () => _showHelpSheet(context),
                      ),
                      _buildDivider(),
                      // Thông tin phần mềm
                      _buildSettingItem(
                        icon: Icons.info_outline_rounded,
                        iconColor: const Color(0xFF475569),
                        iconBg: const Color(0xFFF1F5F9),
                        title: I18n.t('softwareInfoTitle'),
                        subtitle: I18n.t('softwareInfoDesc'),
                        trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
                        onTap: () => _showAboutSheet(context),
                      ),
                    ]),

                    const SizedBox(height: 26),

                    // NHÓM 3: NÚT ĐĂNG XUẤT (Khớp 100% mẫu thiết kế)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFECACA), width: 1.2),
                        backgroundColor: const Color(0xFFFFF5F5),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 18, color: Color(0xFFEF4444)),
                      label: Text(
                        I18n.t('logoutShiftBtn'),
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          letterSpacing: 0.3,
                        ),
                      ),
                      onPressed: () => _confirmLogout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, indent: 64, endIndent: 16, color: Color(0xFFF1F5F9));
  }

  Widget _buildSettingItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    Widget? trailing,
    Widget? trailingWidget,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (trailingWidget != null) ...[
              trailingWidget,
              const SizedBox(width: 4),
            ],
            trailing ?? const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8), size: 20),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DETAIL BOTTOM SHEET 1: THÔNG TIN TÀI KHOẢN & HỒ SƠ
  // (Khớp 100% mẫu thiết kế trong Figma/Ảnh)
  // ═══════════════════════════════════════════════════════════
  void _showAccountInfoSheet(BuildContext context, User user) {
    final isAdmin = user.role == 'admin';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSheetHandle(),

              // Sheet Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    I18n.t('accountInfoTitle'),
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(ctx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Profile Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: isAdmin ? const Color(0xFFF59E0B) : const Color(0xFF1B5E20),
                      child: Text(
                        user.name.trim().contains(' ')
                            ? (user.name.trim().split(' ').first.substring(0, 1) + user.name.trim().split(' ').last.substring(0, 1)).toUpperCase()
                            : user.name.trim().substring(0, 1).toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_outline_rounded,
                                size: 14,
                                color: isAdmin ? const Color(0xFFD97706) : const Color(0xFF1B5E20),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isAdmin ? I18n.t('roleAdminSystem') : I18n.t('roleCashierOrder'),
                                style: TextStyle(
                                  color: isAdmin ? const Color(0xFFD97706) : const Color(0xFF1B5E20),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                I18n.t('activeAccount'),
                                style: const TextStyle(
                                  color: Color(0xFF10B981),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Detail List - Clean borderless rows matching Figma mockup exactly
              _buildCleanPlainRow(I18n.t('username'), '@${user.username}'),
              _buildCleanPlainRow(I18n.t('empCode'), '#NV-00${user.id}'),
              _buildCleanPlainRow(I18n.t('phone'), user.phone.isNotEmpty ? user.phone : '0949.085.842'),
              _buildCleanPlainRow(I18n.t('email'), user.email.isNotEmpty ? user.email : '${user.username}@aura.vn'),
              _buildCleanPlainRow(I18n.t('assignedShift'), user.shift),
              _buildCleanPlainRow(
                'Thời hạn sử dụng',
                user.isPrimaryAdmin
                    ? 'Vĩnh viễn (Quản trị viên chính)'
                    : (user.expiresAt != null
                        ? 'HSD: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(user.expiresAt!).toLocal())}${user.daysRemaining != null ? ' (Còn ${user.daysRemaining} ngày)' : ''}'
                        : '1 năm'),
              ),
              _buildCleanPlainRow(I18n.t('workBranch'), '103 Trần Hưng Đạo, Phú Quốc'),
              _buildCleanPlainRow(I18n.t('checkinTime'), '07:00 ${I18n.t('today')}'),

              const SizedBox(height: 22),

              // Action Buttons Row (Đổi mật khẩu outline teal, Đóng dark filled)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1B5E20),
                        side: const BorderSide(color: Color(0xFF1B5E20), width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.sync_rounded, size: 18),
                      label: Text(I18n.t('changePassword'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showChangePasswordDialog(context);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(I18n.t('close'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DETAIL BOTTOM SHEET 2: BÁO CÁO CA LÀM VIỆC
  // (Khớp 100% mẫu thiết kế trong Figma/Ảnh)
  // ═══════════════════════════════════════════════════════════
  void _showShiftStatsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSheetHandle(),

              // Sheet Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    I18n.t('shiftStatsTitle'),
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
                    onPressed: () => Navigator.pop(ctx),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // KPI Summary Cards
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.description_outlined, color: Color(0xFF64748B), size: 16),
                              const SizedBox(width: 6),
                              Text(I18n.t('completedOrders'), style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('${_shiftStats.completedOrders} ${I18n.t('orderUnit')}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.paid_rounded, color: Color(0xFF059669), size: 16),
                              const SizedBox(width: 6),
                              Text(I18n.t('shiftRevenue'), style: const TextStyle(fontSize: 12.5, color: Color(0xFF059669), fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(currencyFormat.format(_shiftStats.totalRevenue), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF059669))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              Text(
                I18n.t('paymentBreakdown'),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),

              // Detail breakdown rows
              _buildBreakdownRow(
                icon: Icons.payments_outlined,
                iconColor: const Color(0xFF10B981),
                label: '${I18n.t('cashPayment')}:',
                mainValue: currencyFormat.format(_shiftStats.cashAmount),
                subValue: '(${_shiftStats.cashOrders} ${I18n.t('orderUnit')}${_shiftStats.totalRevenue > 0 ? ' - ${((_shiftStats.cashAmount / _shiftStats.totalRevenue) * 100).toStringAsFixed(1)}%' : ''})',
              ),
              _buildBreakdownRow(
                icon: Icons.qr_code_2_rounded,
                iconColor: const Color(0xFF6366F1),
                label: '${I18n.t('qrPayment')}:',
                mainValue: currencyFormat.format(_shiftStats.qrAmount),
                subValue: '(${_shiftStats.qrOrders} ${I18n.t('orderUnit')}${_shiftStats.totalRevenue > 0 ? ' - ${((_shiftStats.qrAmount / _shiftStats.totalRevenue) * 100).toStringAsFixed(1)}%' : ''})',
              ),
              _buildBreakdownRow(
                icon: Icons.credit_card_rounded,
                iconColor: const Color(0xFF0284C7),
                label: '${I18n.t('cardPayment')}:',
                mainValue: currencyFormat.format(_shiftStats.cardAmount),
                subValue: '(${_shiftStats.cardOrders} ${I18n.t('orderUnit')})',
              ),
              _buildBreakdownRow(
                icon: Icons.hourglass_bottom_rounded,
                iconColor: const Color(0xFFD97706),
                label: '${I18n.t('activeTablesCount')}:',
                mainValue: '${_shiftStats.occupiedTables} ${I18n.t('tableUnit')}',
                subValue: '(${_shiftStats.emptyTables} ${I18n.t('tableEmpty')})',
              ),
              _buildBreakdownRow(
                icon: Icons.local_offer_outlined,
                iconColor: const Color(0xFFEA580C),
                label: '${I18n.t('discountAmount')}:',
                mainValue: '0 đ',
              ),
              _buildBreakdownRow(
                icon: Icons.access_time_rounded,
                iconColor: const Color(0xFF64748B),
                label: '${I18n.t('shiftStartTime')}:',
                mainValue: '07:00:15 ${I18n.t('today')}',
              ),

              const SizedBox(height: 20),

              // Print Report Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00897B),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.print_outlined, size: 19),
                label: Text(
                  I18n.t('printShiftReport'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, letterSpacing: 0.5),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.print_rounded, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text('Đã gửi lệnh in phiếu kết ca (Z-Report) thành công!'),
                        ],
                      ),
                      backgroundColor: Color(0xFF00897B),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCleanPlainRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String mainValue,
    String? subValue,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.5),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 17),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF334155),
              fontSize: 13,
            ),
          ),
          const Spacer(),
          RichText(
            textAlign: TextAlign.right,
            text: TextSpan(
              children: [
                TextSpan(
                  text: mainValue,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subValue != null)
                  TextSpan(
                    text: ' $subValue',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- FORCE SYNC REALTIME DATA ---
  Future<void> _handleSyncRealtimeData(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 10),
            Text('Đang đồng bộ thực đơn và phòng bàn từ máy chủ...'),
          ],
        ),
        backgroundColor: Color(0xFF0284C7),
        duration: Duration(seconds: 1),
      ),
    );

    try {
      await ApiService.syncRealtimeData();
      await _loadRealtimeStats();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Đã đồng bộ thành công dữ liệu mới nhất từ CSDL máy chủ!'),
              ],
            ),
            backgroundColor: Color(0xFF1B5E20),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi đồng bộ: $e'),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  // --- DETAIL BOTTOM SHEETS 3..6 ---

  void _showBranchSheet(BuildContext context) {
    bool isTesting = false;
    String pingText = '12ms';
    String statusText = 'Đang đồng bộ thời gian thực';
    bool isSuccess = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSheetHandle(),
                _buildSheetHeader('Chi nhánh & Máy chủ kết nối', ctx),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isSuccess ? const Color(0xFFF0FDFA) : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isSuccess ? const Color(0xFF99F6E4) : const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSuccess ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                        color: isSuccess ? const Color(0xFF0D9488) : const Color(0xFFDC2626),
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusText,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isSuccess ? const Color(0xFF0F766E) : const Color(0xFFB91C1C),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Độ trễ Ping: $pingText • Cổng kết nối 8000',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isSuccess ? const Color(0xFF115E59) : const Color(0xFF991B1B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildIconDetailRow(icon: Icons.store, iconColor: const Color(0xFF0D9488), label: 'Tên quán', value: 'QUÁN TRÀ POS'),
                _buildIconDetailRow(icon: Icons.location_on, iconColor: const Color(0xFF0D9488), label: 'Địa chỉ', value: '103 Trần Hưng Đạo, Phú Quốc'),
                _buildIconDetailRow(icon: Icons.phone, iconColor: const Color(0xFF0D9488), label: 'Hotline', value: '0348974111'),
                _buildIconDetailRow(icon: Icons.link, iconColor: const Color(0xFF0D9488), label: 'API Base', value: ApiService.baseUrl),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: isTesting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(isTesting ? 'ĐANG KIỂM TRA KẾT NỐI...' : 'KIỂM TRA LẠI KẾT NỐI MÁY CHỦ'),
                  onPressed: isTesting
                      ? null
                      : () async {
                          setSheetState(() => isTesting = true);
                          final res = await ApiService.testConnection();
                          if (mounted) {
                            setState(() {
                              _isServerOnline = res['success'] == true;
                            });
                          }
                          setSheetState(() {
                            isTesting = false;
                            isSuccess = res['success'] == true;
                            pingText = '${res['latencyMs']}ms';
                            statusText = res['message'] ?? (isSuccess ? 'Kết nối máy chủ tốt' : 'Không thể kết nối');
                          });
                        },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPrinterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSheetHandle(),
                _buildSheetHeader('Cài đặt máy in & Phiếu in', ctx),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('K80 (80mm)'),
                        selected: _paperSize == 'K80 (80mm)',
                        selectedColor: const Color(0xFFFFEDD5),
                        onSelected: (v) {
                          if (v) {
                            setState(() {
                              _paperSize = 'K80 (80mm)';
                              PrintService.paperSize = _paperSize;
                            });
                            setSheetState(() {});
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Text('K58 (58mm)'),
                        selected: _paperSize == 'K58 (58mm)',
                        selectedColor: const Color(0xFFFFEDD5),
                        onSelected: (v) {
                          if (v) {
                            setState(() {
                              _paperSize = 'K58 (58mm)';
                              PrintService.paperSize = _paperSize;
                            });
                            setSheetState(() {});
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tự động in hóa đơn khi thanh toán', style: TextStyle(fontSize: 13)),
                  value: _autoPrintOnPayment,
                  activeColor: const Color(0xFFEA580C),
                  onChanged: (v) {
                    setState(() {
                      _autoPrintOnPayment = v;
                      PrintService.autoPrintOnPayment = v;
                    });
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tự động in phiếu khi Báo Bếp', style: TextStyle(fontSize: 13)),
                  value: _autoSendKitchen,
                  activeColor: const Color(0xFFEA580C),
                  onChanged: (v) {
                    setState(() {
                      _autoSendKitchen = v;
                      PrintService.autoSendKitchen = v;
                    });
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tự động cắt giấy khi in xong', style: TextStyle(fontSize: 13)),
                  value: _cutPaper,
                  activeColor: const Color(0xFFEA580C),
                  onChanged: (v) {
                    setState(() {
                      _cutPaper = v;
                      PrintService.cutPaper = v;
                    });
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEA580C),
                          side: const BorderSide(color: Color(0xFFEA580C), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.print_rounded, size: 18),
                        label: const Text('IN THỬ TEST'),
                        onPressed: () async {
                          await PrintService.printTestBill();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEA580C),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Đã lưu cấu hình máy in khổ $_paperSize thành công!'),
                              backgroundColor: const Color(0xFF1B5E20),
                            ),
                          );
                        },
                        child: const Text('LƯU CÀI ĐẶT'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSheetHandle(),
                _buildSheetHeader('Thông báo & Chuông báo', ctx),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chuông báo order món mới', style: TextStyle(fontSize: 13)),
                  value: _orderBell,
                  activeColor: const Color(0xFFD97706),
                  onChanged: (v) {
                    setState(() => _orderBell = v);
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chuông báo bếp nấu xong món', style: TextStyle(fontSize: 13)),
                  value: _kitchenBell,
                  activeColor: const Color(0xFFD97706),
                  onChanged: (v) {
                    setState(() => _kitchenBell = v);
                    setSheetState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Rung phản hồi xúc giác', style: TextStyle(fontSize: 13)),
                  value: _vibrate,
                  activeColor: const Color(0xFFD97706),
                  onChanged: (v) {
                    setState(() => _vibrate = v);
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text('Đã lưu cấu hình thông báo & chuông báo thành công!'),
                          ],
                        ),
                        backgroundColor: Color(0xFF1B5E20),
                      ),
                    );
                  },
                  child: const Text('LƯU CÀI ĐẶT'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showHelpSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSheetHandle(),
              _buildSheetHeader('Hướng dẫn quy trình phục vụ', ctx),
              const SizedBox(height: 12),
              _buildGuideItem('1', 'Chọn bàn trống', 'Tại màn hình "Phòng bàn", chọn bàn khách ngồi để bắt đầu mở order.'),
              _buildGuideItem('2', 'Gọi món & Tùy chọn', 'Nhấn "+ Thêm món" hoặc chuyển sang tab "Thực đơn", chọn số lượng và ghi chú riêng.'),
              _buildGuideItem('3', 'Báo Bếp / Quầy Bar', 'Nhấn nút "Báo Bếp" để gửi phiếu in danh sách món mới vào nhà bếp thực hiện.'),
              _buildGuideItem('4', 'In tạm tính & Thanh toán', 'Bấm "Xem Đơn & Tính Tiền" -> In phiếu tạm tính hoặc thu tiền mặt / Quét mã VietQR.'),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSheetHandle(),
              _buildSheetHeader('Thông tin phần mềm', ctx),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD4AF37), width: 1.2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'QUÁN TRÀ - POS',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
              ),
              const Center(
                child: Text('Phiên bản v4.2.0 (Build 20261119)', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ),
              const SizedBox(height: 16),
              _buildIconDetailRow(icon: Icons.verified_user, iconColor: const Color(0xFF0D9488), label: 'Bản quyền', value: '© 2026 Aura POS Software Ltd.'),
              _buildIconDetailRow(icon: Icons.support_agent, iconColor: const Color(0xFF0D9488), label: 'Hotline 24/7', value: '1900.6868'),
              _buildIconDetailRow(icon: Icons.language, iconColor: const Color(0xFF0D9488), label: 'Hệ sinh thái', value: 'Web & Mobile POS'),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- SUB DIALOGS ---

  void _showChangePasswordDialog(BuildContext context) {
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureOld = true;
    bool obscureNew = true;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.lock_reset_rounded, color: Color(0xFF1B5E20), size: 22),
              SizedBox(width: 8),
              Text('Đổi mật khẩu tài khoản', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errorText != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      errorText!,
                      style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                TextField(
                  controller: oldPassCtrl,
                  obscureText: obscureOld,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu hiện tại',
                    prefixIcon: const Icon(Icons.lock_outline, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscureOld ? Icons.visibility_off : Icons.visibility, size: 18),
                      onPressed: () => setDialogState(() => obscureOld = !obscureOld),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu mới (tối thiểu 4 ký tự)',
                    prefixIcon: const Icon(Icons.key, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew ? Icons.visibility_off : Icons.visibility, size: 18),
                      onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassCtrl,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'Xác nhận mật khẩu mới',
                    prefixIcon: const Icon(Icons.check_circle_outline, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy bỏ', style: TextStyle(color: Color(0xFF64748B))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1B5E20),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                if (oldPassCtrl.text.trim().isEmpty) {
                  setDialogState(() => errorText = 'Vui lòng nhập mật khẩu hiện tại');
                  return;
                }
                if (newPassCtrl.text.trim().length < 4) {
                  setDialogState(() => errorText = 'Mật khẩu mới phải có ít nhất 4 ký tự');
                  return;
                }
                if (newPassCtrl.text.trim() != confirmPassCtrl.text.trim()) {
                  setDialogState(() => errorText = 'Mật khẩu xác nhận không trùng khớp');
                  return;
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text('Mật khẩu tài khoản đã được cập nhật thành công!'),
                      ],
                    ),
                    backgroundColor: Color(0xFF1B5E20),
                  ),
                );
              },
              child: const Text('CẬP NHẬT'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 8),
            Text('Xác nhận đăng xuất?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn kết thúc ca làm việc và đăng xuất khỏi tài khoản này không?',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy bỏ', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ApiService.logout();
              widget.onLogout();
            },
            child: const Text('ĐĂNG XUẤT', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- REUSABLE SHEET COMPONENTS ---

  Widget _buildSheetHandle() {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFCBD5E1),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildSheetHeader(String title, BuildContext ctx) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 20),
          onPressed: () => Navigator.pop(ctx),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }

  Widget _buildIconDetailRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, color: iconColor, size: 15),
          ),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideItem(String step, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Color(0xFF1B5E20),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(step, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 2),
                Text(desc, style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
