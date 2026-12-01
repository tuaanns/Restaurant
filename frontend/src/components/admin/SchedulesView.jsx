import React, { useState, useEffect, useMemo } from 'react';
import {
  Calendar, Plus, ChevronLeft, ChevronRight, Clock, Edit3, Trash2,
  Copy, Users, CheckCircle2, XCircle, RotateCcw, List, LayoutGrid, X
} from 'lucide-react';
import { api } from '../../api';
import { useLanguage } from '../../i18n/LanguageContext';
import { ConfirmDeleteModal } from '../modals/ConfirmDeleteModal';
import { DatePicker } from '../ui/DatePicker';
import { computeShiftDurationHours } from './ShiftsView';

function toLocalYmd(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function getMondayOfWeek(date) {
  const d = new Date(date.getFullYear(), date.getMonth(), date.getDate());
  const day = d.getDay(); // 0=Sun, 1=Mon...
  const diff = day === 0 ? -6 : 1 - day;
  d.setDate(d.getDate() + diff);
  return d;
}

export function SchedulesView({
  users = [],
  shifts = [],
  onShowToast = null,
}) {
  const { lang, t } = useLanguage();
  const localeMap = { vi: 'vi-VN', en: 'en-US', ko: 'ko-KR', ru: 'ru-RU' };
  const currentLocale = localeMap[lang] || 'vi-VN';

  const THEME = {
    forest: '#1B5E20',
    darkForest: '#2E7D32',
    lightFoam: '#E8F5E9',
    softBg: '#f8fafc',
    border: '#e2e8f0',
    slateDark: '#0f172a',
    slateBody: '#334155',
    slateMuted: '#64748b',
    danger: '#ef4444',
    dangerBg: '#fee2e2',
  };

  // Week navigation state (starts at Monday of current week)
  const [weekStart, setWeekStart] = useState(() => getMondayOfWeek(new Date()));
  const [viewMode, setViewMode] = useState('grid'); // 'grid' | 'list'
  const [schedules, setSchedules] = useState([]);
  const [loading, setLoading] = useState(true);

  // Filters
  const [filterUserId, setFilterUserId] = useState('all');
  const [filterShiftId, setFilterShiftId] = useState('all');
  const [filterStatus, setFilterStatus] = useState('all');

  // Add / Edit Modal state
  const [showModal, setShowModal] = useState(false);
  const [editingItem, setEditingItem] = useState(null);
  const [selectedUserIds, setSelectedUserIds] = useState([]);
  const [selectedShiftId, setSelectedShiftId] = useState('');
  const [customShiftName, setCustomShiftName] = useState('');
  const [startTime, setStartTime] = useState('07:00');
  const [endTime, setEndTime] = useState('15:00');
  const [workDate, setWorkDate] = useState(() => toLocalYmd(new Date()));
  const [selectedDates, setSelectedDates] = useState([]); // multi-day selection when adding
  const [status, setStatus] = useState('scheduled');
  const [note, setNote] = useState('');
  const [submitting, setSubmitting] = useState(false);

  // Delete modal
  const [deleteTarget, setDeleteTarget] = useState(null);

  const todayYmd = useMemo(() => toLocalYmd(new Date()), []);

  // Build 7 days of current week (Mon -> Sun)
  const weekDays = useMemo(() => {
    const dayKeys = [
      'admin.schedulesView.dayMon',
      'admin.schedulesView.dayTue',
      'admin.schedulesView.dayWed',
      'admin.schedulesView.dayThu',
      'admin.schedulesView.dayFri',
      'admin.schedulesView.daySat',
      'admin.schedulesView.daySun',
    ];
    return Array.from({ length: 7 }, (_, i) => {
      const d = new Date(weekStart.getTime());
      d.setDate(d.getDate() + i);
      const ymd = toLocalYmd(d);
      return {
        index: i,
        dateObj: d,
        ymd,
        dayLabel: t(dayKeys[i]),
        shortDate: `${String(d.getDate()).padStart(2, '0')}/${String(d.getMonth() + 1).padStart(2, '0')}`,
        isToday: ymd === todayYmd,
      };
    });
  }, [weekStart, todayYmd, t]);

  const weekStartYmd = weekDays[0].ymd;
  const weekEndYmd = weekDays[6].ymd;

  const notify = (msg, type = 'success') => {
    if (onShowToast) onShowToast(msg, type);
  };

  const loadSchedules = async () => {
    setLoading(true);
    try {
      const res = await api.getAdminSchedules({
        start_date: weekStartYmd,
        end_date: weekEndYmd,
      });
      if (res?.schedules && Array.isArray(res.schedules)) {
        setSchedules(res.schedules);
      }
    } catch (err) {
      console.warn('Error loading schedules:', err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadSchedules();
  }, [weekStartYmd, weekEndYmd]);

  const isFiltered = filterUserId !== 'all' || filterShiftId !== 'all' || filterStatus !== 'all';

  const resetFilters = () => {
    setFilterUserId('all');
    setFilterShiftId('all');
    setFilterStatus('all');
  };

  // Filtered schedules
  const filteredSchedules = useMemo(() => {
    return schedules.filter(s => {
      if (filterUserId !== 'all' && String(s.user_id) !== String(filterUserId)) return false;
      if (filterShiftId !== 'all' && String(s.shift_id) !== String(filterShiftId)) return false;
      if (filterStatus !== 'all' && s.status !== filterStatus) return false;
      return true;
    });
  }, [schedules, filterUserId, filterShiftId, filterStatus]);

  // Users shown in the matrix rows
  const visibleUsers = useMemo(() => {
    if (filterUserId !== 'all') {
      return users.filter(u => String(u.id) === String(filterUserId));
    }
    return users;
  }, [users, filterUserId]);

  const shiftPalette = (item) => {
    if (item.status === 'absent') {
      return { bg: '#fef2f2', border: '#fecaca', text: '#b91c1c' };
    }
    if (item.status === 'completed') {
      return { bg: '#ecfdf5', border: '#a7f3d0', text: '#047857' };
    }
    const name = (item.shift_name || '').toLowerCase();
    if (name.includes('sáng')) return { bg: '#f0fdf4', border: '#bbf7d0', text: '#15803d' };
    if (name.includes('chiều')) return { bg: '#fffbeb', border: '#fde68a', text: '#b45309' };
    if (name.includes('tối') || name.includes('đêm')) return { bg: '#f5f3ff', border: '#ddd6fe', text: '#6d28d9' };
    return { bg: '#eff6ff', border: '#bfdbfe', text: '#1d4ed8' };
  };

  const getStatusBadge = (st) => {
    if (st === 'completed') {
      return { label: t('admin.schedulesView.statusCompleted'), bg: '#ecfdf5', color: '#059669' };
    }
    if (st === 'absent') {
      return { label: t('admin.schedulesView.statusAbsent'), bg: '#fef2f2', color: '#dc2626' };
    }
    return { label: t('admin.schedulesView.statusScheduled'), bg: '#eff6ff', color: '#1d4ed8' };
  };

  // Modal helpers
  const activeShifts = useMemo(() => shifts.filter(s => s.is_active !== false), [shifts]);

  const handleSelectShiftInModal = (sid) => {
    setSelectedShiftId(sid);
    const found = shifts.find(s => String(s.id) === String(sid));
    if (found) {
      setCustomShiftName(found.name);
      setStartTime(found.start_time);
      setEndTime(found.end_time);
    }
  };

  const openAddModal = (presetUserId = null, presetDate = null) => {
    setEditingItem(null);
    const uid = presetUserId || (filterUserId !== 'all' ? Number(filterUserId) : users[0]?.id);
    setSelectedUserIds(uid ? [Number(uid)] : []);

    const defShift = activeShifts[0] || shifts[0];
    if (defShift) {
      setSelectedShiftId(String(defShift.id));
      setCustomShiftName(defShift.name);
      setStartTime(defShift.start_time);
      setEndTime(defShift.end_time);
    } else {
      setSelectedShiftId('');
      setCustomShiftName('Ca sáng');
      setStartTime('07:00');
      setEndTime('15:00');
    }

    const dYmd = presetDate || (weekDays.some(d => d.isToday) ? todayYmd : weekStartYmd);
    setWorkDate(dYmd);
    setSelectedDates([dYmd]);
    setStatus('scheduled');
    setNote('');
    setShowModal(true);
  };

  const openEditModal = (item) => {
    setEditingItem(item);
    setSelectedUserIds([Number(item.user_id)]);
    setSelectedShiftId(item.shift_id ? String(item.shift_id) : '');
    setCustomShiftName(item.shift_name || '');
    setStartTime(item.start_time || '07:00');
    setEndTime(item.end_time || '15:00');
    setWorkDate(String(item.work_date || '').slice(0, 10));
    setSelectedDates([String(item.work_date || '').slice(0, 10)]);
    setStatus(item.status || 'scheduled');
    setNote(item.note || '');
    setShowModal(true);
  };

  const toggleUserSelection = (uid) => {
    const idNum = Number(uid);
    setSelectedUserIds(prev => (prev.includes(idNum) ? prev.filter(x => x !== idNum) : [...prev, idNum]));
  };

  const toggleDateSelection = (ymd) => {
    setSelectedDates(prev => (prev.includes(ymd) ? prev.filter(x => x !== ymd) : [...prev, ymd]));
  };

  const selectAllWeekDays = () => {
    const allYmds = weekDays.map(d => d.ymd);
    const allSelected = allYmds.every(y => selectedDates.includes(y));
    setSelectedDates(allSelected ? [workDate] : allYmds);
  };

  const handleSave = async (e) => {
    e.preventDefault();
    if (submitting) return;
    if (selectedUserIds.length === 0) {
      alert(t('admin.schedulesView.selectStaffAlert'));
      return;
    }

    setSubmitting(true);
    try {
      if (editingItem) {
        const res = await api.updateAdminSchedule(editingItem.id, {
          user_id: selectedUserIds[0],
          shift_id: selectedShiftId ? Number(selectedShiftId) : null,
          work_date: workDate,
          shift_name: customShiftName.trim() || undefined,
          start_time: startTime,
          end_time: endTime,
          status,
          note: note.trim(),
        });
        if (res?.schedule) {
          setSchedules(prev => prev.map(s => String(s.id) === String(editingItem.id) ? res.schedule : s));
        } else {
          await loadSchedules();
        }
        setShowModal(false);
        notify(t('admin.schedulesView.updateSuccess'), 'success');
      } else {
        const datesToUse = selectedDates.length > 0 ? selectedDates : [workDate];
        if (datesToUse.length === 0) {
          alert(t('admin.schedulesView.selectDateAlert'));
          setSubmitting(false);
          return;
        }
        const res = await api.addAdminSchedule({
          user_ids: selectedUserIds,
          shift_id: selectedShiftId ? Number(selectedShiftId) : null,
          work_dates: datesToUse,
          shift_name: customShiftName.trim() || undefined,
          start_time: startTime,
          end_time: endTime,
          status,
          note: note.trim(),
        });
        await loadSchedules();
        setShowModal(false);
        notify(res?.message || t('admin.schedulesView.addSuccess'), 'success');
      }
    } catch (err) {
      notify(err?.response?.data?.message || t('admin.schedulesView.saveError'), 'error');
    } finally {
      setSubmitting(false);
    }
  };

  const confirmDelete = async () => {
    if (!deleteTarget) return;
    const idToDelete = deleteTarget.id;
    setDeleteTarget(null);
    setShowModal(false);
    setSchedules(prev => prev.filter(s => String(s.id) !== String(idToDelete)));
    try {
      await api.deleteAdminSchedule(idToDelete);
      notify(t('admin.schedulesView.deleteSuccess'), 'success');
    } catch (err) {
      notify(err?.response?.data?.message || t('admin.schedulesView.saveError'), 'error');
      await loadSchedules();
    }
  };

  const handleCopyPrevWeek = async () => {
    try {
      const res = await api.copyPreviousWeekSchedules(weekStartYmd);
      await loadSchedules();
      notify(res?.message || t('admin.schedulesView.copySuccess'), 'success');
    } catch (err) {
      notify(err?.response?.data?.message || t('admin.schedulesView.saveError'), 'error');
    }
  };

  const shiftNavWeek = (deltaDays) => {
    setWeekStart(prev => {
      const next = new Date(prev.getTime());
      next.setDate(next.getDate() + deltaDays);
      return next;
    });
  };

  const inputStyle = {
    width: '100%',
    padding: '8px 10px',
    borderRadius: '6px',
    border: '1px solid #cbd5e1',
    marginTop: '4px',
    fontSize: '13px',
    boxSizing: 'border-box',
    outline: 'none',
    fontFamily: 'inherit',
  };
  const labelStyle = { fontSize: '12px', fontWeight: 600, color: '#475569' };

  return (
    <div style={{ display: 'flex', gap: '16px', alignItems: 'flex-start' }}>

      {/* ══════════════ LEFT SIDEBAR: FILTER CARD ══════════════ */}
      <aside style={{
        width: '260px',
        flexShrink: 0,
        backgroundColor: '#ffffff',
        borderRadius: '12px',
        border: `1px solid ${THEME.border}`,
        padding: '16px',
        boxShadow: '0 1px 3px rgba(0,0,0,0.03)',
        alignSelf: 'flex-start'
      }}>
        <div style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          marginBottom: '16px',
          paddingBottom: '12px',
          borderBottom: `1px solid ${THEME.border}`
        }}>
          <h2 style={{ fontSize: '16.5px', fontWeight: 800, color: THEME.slateDark, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
            <Calendar size={18} color={THEME.forest} />
            <span>{t('admin.schedulesView.title')}</span>
          </h2>
          {isFiltered && (
            <button
              onClick={resetFilters}
              title={t('admin.customersView.resetFilters')}
              style={{
                background: 'none',
                border: 'none',
                color: THEME.forest,
                fontSize: '12px',
                fontWeight: 600,
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                gap: '4px'
              }}
            >
              <RotateCcw size={12} /> {t('admin.customersView.resetFilters')}
            </button>
          )}
        </div>

        {/* 1. Filter by Staff */}
        <div style={{ marginBottom: '16px' }}>
          <div style={{ fontSize: '13px', fontWeight: 700, color: THEME.slateDark, marginBottom: '6px' }}>
            {t('admin.schedulesView.filterStaff')}
          </div>
          <select
            value={filterUserId}
            onChange={e => setFilterUserId(e.target.value)}
            style={{
              width: '100%', padding: '8px 10px', borderRadius: '8px',
              border: `1px solid ${THEME.border}`, fontSize: '13px',
              color: THEME.slateDark, backgroundColor: '#fff', outline: 'none'
            }}
          >
            <option value="all">{t('admin.schedulesView.allStaff')} ({users.length})</option>
            {users.map(u => (
              <option key={u.id} value={u.id}>{u.name} ({u.username})</option>
            ))}
          </select>
        </div>

        {/* 2. Filter by Shift */}
        <div style={{ marginBottom: '16px' }}>
          <div style={{ fontSize: '13px', fontWeight: 700, color: THEME.slateDark, marginBottom: '6px' }}>
            {t('admin.schedulesView.filterShift')}
          </div>
          <select
            value={filterShiftId}
            onChange={e => setFilterShiftId(e.target.value)}
            style={{
              width: '100%', padding: '8px 10px', borderRadius: '8px',
              border: `1px solid ${THEME.border}`, fontSize: '13px',
              color: THEME.slateDark, backgroundColor: '#fff', outline: 'none'
            }}
          >
            <option value="all">{t('admin.schedulesView.allShifts')}</option>
            {shifts.map(s => (
              <option key={s.id} value={s.id}>{s.name} ({s.start_time} - {s.end_time})</option>
            ))}
          </select>
        </div>

        {/* 3. Filter by Status */}
        <div style={{ marginBottom: '10px' }}>
          <div style={{ fontSize: '13px', fontWeight: 700, color: THEME.slateDark, marginBottom: '8px' }}>
            {t('admin.schedulesView.filterStatus')}
          </div>
          {[
            { val: 'all', label: t('admin.schedulesView.allStatuses') },
            { val: 'scheduled', label: t('admin.schedulesView.statusScheduled') },
            { val: 'completed', label: t('admin.schedulesView.statusCompleted') },
            { val: 'absent', label: t('admin.schedulesView.statusAbsent') },
          ].map(opt => (
            <label key={opt.val} style={{ display: 'flex', alignItems: 'center', gap: '8px', fontSize: '13px', color: THEME.slateBody, cursor: 'pointer', marginBottom: '6px' }}>
              <input
                type="radio"
                name="scheduleStatusFilter"
                checked={filterStatus === opt.val}
                onChange={() => setFilterStatus(opt.val)}
                style={{ accentColor: THEME.forest }}
              />
              <span>{opt.label}</span>
            </label>
          ))}
        </div>
      </aside>

      {/* ══════════════ RIGHT MAIN CONTENT ══════════════ */}
      <main style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: '14px' }}>

        {/* Top Bar: Week Navigator + View Switcher + Actions */}
        <div style={{
          backgroundColor: '#ffffff',
          borderRadius: '12px',
          border: `1px solid ${THEME.border}`,
          padding: '12px 16px',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: '12px',
          flexWrap: 'wrap',
          boxShadow: '0 1px 3px rgba(0,0,0,0.03)'
        }}>
          {/* Week navigation */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
            <button
              onClick={() => shiftNavWeek(-7)}
              title={t('admin.schedulesView.prevWeek')}
              style={{
                padding: '7px 10px', borderRadius: '8px', border: `1px solid ${THEME.border}`,
                backgroundColor: '#fff', color: THEME.slateDark, cursor: 'pointer',
                display: 'inline-flex', alignItems: 'center', gap: '4px', fontSize: '12.5px', fontWeight: 600
              }}
            >
              <ChevronLeft size={15} />
              <span>{t('admin.schedulesView.prevWeek')}</span>
            </button>

            <div style={{
              padding: '7px 14px', borderRadius: '8px', backgroundColor: THEME.lightFoam,
              color: THEME.forest, fontWeight: 800, fontSize: '13px', display: 'inline-flex', alignItems: 'center', gap: '6px'
            }}>
              <Calendar size={14} />
              <span>
                {weekDays[0].shortDate} – {weekDays[6].shortDate}/{weekDays[6].dateObj.getFullYear()}
              </span>
            </div>

            <button
              onClick={() => shiftNavWeek(7)}
              title={t('admin.schedulesView.nextWeek')}
              style={{
                padding: '7px 10px', borderRadius: '8px', border: `1px solid ${THEME.border}`,
                backgroundColor: '#fff', color: THEME.slateDark, cursor: 'pointer',
                display: 'inline-flex', alignItems: 'center', gap: '4px', fontSize: '12.5px', fontWeight: 600
              }}
            >
              <span>{t('admin.schedulesView.nextWeek')}</span>
              <ChevronRight size={15} />
            </button>

            <button
              onClick={() => setWeekStart(getMondayOfWeek(new Date()))}
              style={{
                padding: '7px 12px', borderRadius: '8px', border: `1px solid ${THEME.border}`,
                backgroundColor: '#f8fafc', color: THEME.slateBody, cursor: 'pointer',
                fontSize: '12.5px', fontWeight: 700
              }}
            >
              {t('admin.schedulesView.thisWeek')}
            </button>
          </div>

          {/* Right controls: View mode + Copy Prev Week + Add */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
            <div style={{
              display: 'inline-flex', backgroundColor: '#f1f5f9', padding: '3px',
              borderRadius: '8px', border: `1px solid ${THEME.border}`
            }}>
              <button
                onClick={() => setViewMode('grid')}
                style={{
                  padding: '5px 10px', borderRadius: '6px', border: 'none', cursor: 'pointer',
                  fontSize: '12px', fontWeight: 700, display: 'inline-flex', alignItems: 'center', gap: '5px',
                  backgroundColor: viewMode === 'grid' ? '#fff' : 'transparent',
                  color: viewMode === 'grid' ? THEME.forest : THEME.slateMuted,
                  boxShadow: viewMode === 'grid' ? '0 1px 2px rgba(0,0,0,0.06)' : 'none'
                }}
              >
                <LayoutGrid size={14} />
                <span>{t('admin.schedulesView.viewGrid')}</span>
              </button>
              <button
                onClick={() => setViewMode('list')}
                style={{
                  padding: '5px 10px', borderRadius: '6px', border: 'none', cursor: 'pointer',
                  fontSize: '12px', fontWeight: 700, display: 'inline-flex', alignItems: 'center', gap: '5px',
                  backgroundColor: viewMode === 'list' ? '#fff' : 'transparent',
                  color: viewMode === 'list' ? THEME.forest : THEME.slateMuted,
                  boxShadow: viewMode === 'list' ? '0 1px 2px rgba(0,0,0,0.06)' : 'none'
                }}
              >
                <List size={14} />
                <span>{t('admin.schedulesView.viewList')}</span>
              </button>
            </div>

            <button
              onClick={handleCopyPrevWeek}
              style={{
                padding: '8px 12px', borderRadius: '8px', backgroundColor: '#fff',
                color: THEME.slateDark, border: `1px solid ${THEME.border}`,
                fontSize: '12.5px', fontWeight: 600, cursor: 'pointer',
                display: 'inline-flex', alignItems: 'center', gap: '6px'
              }}
            >
              <Copy size={14} color={THEME.forest} />
              <span>{t('admin.schedulesView.copyPrevWeek')}</span>
            </button>

            <button
              onClick={() => openAddModal()}
              style={{
                padding: '8.5px 16px', borderRadius: '8px', backgroundColor: THEME.forest,
                color: '#ffffff', border: 'none', fontSize: '13px', fontWeight: 700, cursor: 'pointer',
                display: 'inline-flex', alignItems: 'center', gap: '6px',
                boxShadow: '0 1px 2px rgba(27,94,32,0.2)'
              }}
              onMouseEnter={e => e.currentTarget.style.backgroundColor = THEME.darkForest}
              onMouseLeave={e => e.currentTarget.style.backgroundColor = THEME.forest}
            >
              <Plus size={15} />
              <span>{t('admin.schedulesView.addSchedule')}</span>
            </button>
          </div>
        </div>

        {/* Content Card: Grid or List */}
        <div style={{
          backgroundColor: '#ffffff',
          borderRadius: '12px',
          border: `1px solid ${THEME.border}`,
          boxShadow: '0 1px 3px rgba(0,0,0,0.03)',
          overflow: 'hidden'
        }}>
          {loading ? (
            <div style={{ padding: '48px', textAlign: 'center', color: THEME.slateMuted, fontSize: '13.5px' }}>
              {t('admin.schedulesView.loading')}
            </div>
          ) : viewMode === 'grid' ? (
            <div style={{ overflowX: 'auto' }}>
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: '12.5px', tableLayout: 'fixed', minWidth: '920px' }}>
                <thead>
                  <tr style={{ backgroundColor: THEME.softBg, borderBottom: `2px solid ${THEME.border}` }}>
                    <th style={{ width: '190px', padding: '12px 14px', textAlign: 'left', color: THEME.slateMuted, fontWeight: 700 }}>
                      {t('admin.schedulesView.colStaff')}
                    </th>
                    {weekDays.map(d => (
                      <th
                        key={d.ymd}
                        style={{
                          padding: '10px 8px',
                          textAlign: 'center',
                          borderLeft: `1px solid ${THEME.border}`,
                          backgroundColor: d.isToday ? '#E8F5E9' : 'transparent',
                          color: d.isToday ? THEME.forest : THEME.slateDark
                        }}
                      >
                        <div style={{ fontWeight: 800, fontSize: '12.5px' }}>{d.dayLabel}</div>
                        <div style={{ fontSize: '11.5px', fontWeight: 600, color: d.isToday ? THEME.forest : THEME.slateMuted, marginTop: '2px' }}>
                          {d.shortDate}
                          {d.isToday && (
                            <span style={{
                              marginLeft: '4px', padding: '1px 5px', borderRadius: '4px',
                              backgroundColor: THEME.forest, color: '#fff', fontSize: '9.5px'
                            }}>
                              {t('admin.schedulesView.todayBadge')}
                            </span>
                          )}
                        </div>
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {visibleUsers.map(u => {
                    const userWeekItems = filteredSchedules.filter(s => String(s.user_id) === String(u.id));
                    const totalHours = userWeekItems
                      .filter(s => s.status !== 'absent')
                      .reduce((sum, s) => sum + computeShiftDurationHours(s.start_time, s.end_time), 0);

                    return (
                      <tr key={u.id} style={{ borderBottom: `1px solid ${THEME.border}` }}>
                        {/* Staff cell */}
                        <td style={{ padding: '12px 14px', verticalAlign: 'top', backgroundColor: '#fafafa' }}>
                          <div style={{ fontWeight: 700, color: THEME.slateDark, fontSize: '13px' }}>{u.name}</div>
                          <div style={{ fontSize: '11px', color: THEME.slateMuted, marginTop: '2px' }}>
                            {u.role === 'admin' ? t('admin.roleAdmin') : t('admin.roleCashier')}
                          </div>
                          <div style={{
                            marginTop: '6px', display: 'inline-flex', alignItems: 'center', gap: '4px',
                            padding: '2px 7px', borderRadius: '6px', backgroundColor: '#eff6ff',
                            color: '#1d4ed8', fontSize: '11px', fontWeight: 700
                          }}>
                            <Clock size={11} />
                            <span>
                              {userWeekItems.length} {t('admin.schedulesView.shiftsUnit')} · {Math.round(totalHours * 10) / 10} {t('admin.schedulesView.hoursUnit')}
                            </span>
                          </div>
                        </td>

                        {/* 7 day cells */}
                        {weekDays.map(d => {
                          const cellItems = userWeekItems.filter(s => String(s.work_date).slice(0, 10) === d.ymd);
                          return (
                            <td
                              key={d.ymd}
                              style={{
                                padding: '8px 6px',
                                verticalAlign: 'top',
                                borderLeft: `1px solid ${THEME.border}`,
                                backgroundColor: d.isToday ? '#f7fef9' : '#ffffff',
                                minHeight: '78px'
                              }}
                            >
                              <div style={{ display: 'flex', flexDirection: 'column', gap: '5px' }}>
                                {cellItems.map(item => {
                                  const pal = shiftPalette(item);
                                  return (
                                    <div
                                      key={item.id}
                                      onClick={() => openEditModal(item)}
                                      title={item.note || `${item.shift_name} (${item.start_time} - ${item.end_time})`}
                                      style={{
                                        padding: '5px 7px',
                                        borderRadius: '7px',
                                        backgroundColor: pal.bg,
                                        border: `1px solid ${pal.border}`,
                                        color: pal.text,
                                        cursor: 'pointer',
                                        fontSize: '11px',
                                        lineHeight: 1.35,
                                        transition: 'transform 0.1s ease'
                                      }}
                                    >
                                      <div style={{ fontWeight: 800, display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '4px' }}>
                                        <span style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{item.shift_name}</span>
                                        {item.status === 'completed' && <CheckCircle2 size={11} />}
                                        {item.status === 'absent' && <XCircle size={11} />}
                                      </div>
                                      <div style={{ fontSize: '10.5px', opacity: 0.9 }}>
                                        {item.start_time} - {item.end_time}
                                      </div>
                                      {item.note && (
                                        <div style={{ fontSize: '10px', opacity: 0.78, marginTop: '2px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                                          {item.note}
                                        </div>
                                      )}
                                    </div>
                                  );
                                })}

                                <button
                                  type="button"
                                  onClick={() => openAddModal(u.id, d.ymd)}
                                  title={t('admin.schedulesView.addSchedule')}
                                  style={{
                                    width: '100%',
                                    padding: '3px',
                                    borderRadius: '6px',
                                    border: '1px dashed #cbd5e1',
                                    backgroundColor: 'transparent',
                                    color: '#94a3b8',
                                    cursor: 'pointer',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    fontSize: '11px'
                                  }}
                                  onMouseEnter={e => {
                                    e.currentTarget.style.borderColor = THEME.forest;
                                    e.currentTarget.style.color = THEME.forest;
                                    e.currentTarget.style.backgroundColor = THEME.lightFoam;
                                  }}
                                  onMouseLeave={e => {
                                    e.currentTarget.style.borderColor = '#cbd5e1';
                                    e.currentTarget.style.color = '#94a3b8';
                                    e.currentTarget.style.backgroundColor = 'transparent';
                                  }}
                                >
                                  <Plus size={12} />
                                </button>
                              </div>
                            </td>
                          );
                        })}
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          ) : (
            /* Detail List View */
            <div style={{ overflowX: 'auto' }}>
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: '13px' }}>
                <thead>
                  <tr style={{
                    backgroundColor: THEME.softBg,
                    borderBottom: `2px solid ${THEME.border}`,
                    textAlign: 'left',
                    color: THEME.slateMuted,
                    fontSize: '12px',
                    fontWeight: 700
                  }}>
                    <th style={{ padding: '12px 14px' }}>{t('admin.schedulesView.colDate')}</th>
                    <th style={{ padding: '12px 14px' }}>{t('admin.schedulesView.colStaff')}</th>
                    <th style={{ padding: '12px 14px' }}>{t('admin.schedulesView.colShift')}</th>
                    <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.schedulesView.colTime')}</th>
                    <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.schedulesView.colDuration')}</th>
                    <th style={{ padding: '12px 14px' }}>{t('admin.schedulesView.colNote')}</th>
                    <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('status')}</th>
                    <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('actions')}</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredSchedules.length === 0 ? (
                    <tr>
                      <td colSpan={8} style={{ padding: '56px 20px', textAlign: 'center', color: THEME.slateMuted }}>
                        <Calendar size={36} color="#cbd5e1" style={{ margin: '0 auto 10px', display: 'block' }} />
                        <p style={{ margin: 0, fontSize: '14px', fontWeight: 600 }}>{t('admin.schedulesView.emptyList')}</p>
                        <p style={{ margin: '4px 0 0', fontSize: '12px' }}>{t('admin.schedulesView.emptyHint')}</p>
                      </td>
                    </tr>
                  ) : (
                    filteredSchedules.map(item => {
                      const uObj = item.user || users.find(u => String(u.id) === String(item.user_id));
                      const badge = getStatusBadge(item.status);
                      const dur = computeShiftDurationHours(item.start_time, item.end_time);
                      const dObj = new Date(String(item.work_date).slice(0, 10) + 'T00:00:00');
                      return (
                        <tr key={item.id} style={{ borderBottom: `1px solid ${THEME.border}` }}>
                          <td style={{ padding: '11px 14px', fontWeight: 700, color: THEME.slateDark }}>
                            {dObj.toLocaleDateString(currentLocale, { weekday: 'short', day: '2-digit', month: '2-digit', year: 'numeric' })}
                          </td>
                          <td style={{ padding: '11px 14px', fontWeight: 700, color: THEME.forest }}>
                            {uObj?.name || `#${item.user_id}`}
                          </td>
                          <td style={{ padding: '11px 14px', fontWeight: 700 }}>{item.shift_name}</td>
                          <td style={{ padding: '11px 14px', textAlign: 'center', fontWeight: 600, color: '#0284c7' }}>
                            {item.start_time} - {item.end_time}
                          </td>
                          <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                            {dur} {t('admin.schedulesView.hoursUnit')}
                          </td>
                          <td style={{ padding: '11px 14px', color: THEME.slateMuted }}>{item.note || '—'}</td>
                          <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                            <span style={{
                              padding: '2px 8px', borderRadius: '12px', fontSize: '11.5px', fontWeight: 700,
                              backgroundColor: badge.bg, color: badge.color
                            }}>
                              {badge.label}
                            </span>
                          </td>
                          <td style={{ padding: '11px 14px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                            <div style={{ display: 'inline-flex', gap: '6px' }}>
                              <button
                                onClick={() => openEditModal(item)}
                                title={t('edit')}
                                style={{
                                  padding: '6px', borderRadius: '6px', color: THEME.forest,
                                  backgroundColor: THEME.lightFoam, border: 'none', cursor: 'pointer',
                                  display: 'inline-flex', alignItems: 'center'
                                }}
                              >
                                <Edit3 size={14} />
                              </button>
                              <button
                                onClick={() => setDeleteTarget(item)}
                                title={t('delete')}
                                style={{
                                  padding: '6px', borderRadius: '6px', color: THEME.danger,
                                  backgroundColor: THEME.dangerBg, border: 'none', cursor: 'pointer',
                                  display: 'inline-flex', alignItems: 'center'
                                }}
                              >
                                <Trash2 size={14} />
                              </button>
                            </div>
                          </td>
                        </tr>
                      );
                    })
                  )}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </main>

      {/* ══════════════ MODAL: ADD / EDIT SCHEDULE ══════════════ */}
      {showModal && (
        <div style={{ position: 'fixed', inset: 0, backgroundColor: 'rgba(15,23,42,0.65)', backdropFilter: 'blur(3px)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 330, padding: '20px' }}>
          <div style={{ width: '500px', maxWidth: '100%', backgroundColor: '#fff', borderRadius: '12px', padding: '24px', boxShadow: '0 20px 25px -5px rgba(0,0,0,0.2)', maxHeight: '90vh', overflowY: 'auto' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '16px' }}>
              <h3 style={{ fontSize: '16px', fontWeight: 800, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
                <Calendar size={18} color={THEME.forest} />
                <span>{editingItem ? t('admin.schedulesView.editScheduleTitle') : t('admin.schedulesView.createScheduleTitle')}</span>
              </h3>
              <button onClick={() => setShowModal(false)} style={{ background: 'none', border: 'none', cursor: 'pointer', color: '#64748b' }}>
                <X size={20} />
              </button>
            </div>

            <form onSubmit={handleSave} style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
              {/* Staff selector */}
              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <label style={labelStyle}>{t('admin.schedulesView.selectStaffLabel')}: <span style={{ color: '#ef4444' }}>*</span></label>
                  {!editingItem && (
                    <span style={{ fontSize: '11px', color: THEME.slateMuted }}>{t('admin.schedulesView.selectMultipleStaffHint')}</span>
                  )}
                </div>
                {editingItem ? (
                  <select
                    value={selectedUserIds[0] || ''}
                    onChange={e => setSelectedUserIds([Number(e.target.value)])}
                    style={inputStyle}
                  >
                    {users.map(u => (
                      <option key={u.id} value={u.id}>{u.name} ({u.username})</option>
                    ))}
                  </select>
                ) : (
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginTop: '6px' }}>
                    {users.map(u => {
                      const active = selectedUserIds.includes(Number(u.id));
                      return (
                        <button
                          key={u.id}
                          type="button"
                          onClick={() => toggleUserSelection(u.id)}
                          style={{
                            padding: '6px 10px', borderRadius: '8px', fontSize: '12px', fontWeight: 700, cursor: 'pointer',
                            border: active ? `1.5px solid ${THEME.forest}` : '1px solid #cbd5e1',
                            backgroundColor: active ? THEME.lightFoam : '#ffffff',
                            color: active ? THEME.forest : THEME.slateBody,
                            display: 'inline-flex', alignItems: 'center', gap: '5px'
                          }}
                        >
                          <Users size={12} />
                          <span>{u.name}</span>
                        </button>
                      );
                    })}
                  </div>
                )}
              </div>

              {/* Shift selector */}
              <div>
                <label style={labelStyle}>{t('admin.schedulesView.selectShiftLabel')}:</label>
                <select
                  value={selectedShiftId}
                  onChange={e => handleSelectShiftInModal(e.target.value)}
                  style={inputStyle}
                >
                  {activeShifts.map(s => (
                    <option key={s.id} value={s.id}>{s.name} ({s.start_time} - {s.end_time})</option>
                  ))}
                  {!activeShifts.some(s => String(s.id) === String(selectedShiftId)) && selectedShiftId && (
                    <option value={selectedShiftId}>{customShiftName}</option>
                  )}
                </select>
              </div>

              {/* Start / End time */}
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '10px' }}>
                <div>
                  <label style={labelStyle}>{t('admin.schedulesView.startTimeLabel')}:</label>
                  <input type="time" required value={startTime} onChange={e => setStartTime(e.target.value)} style={inputStyle} />
                </div>
                <div>
                  <label style={labelStyle}>{t('admin.schedulesView.endTimeLabel')}:</label>
                  <input type="time" required value={endTime} onChange={e => setEndTime(e.target.value)} style={inputStyle} />
                </div>
              </div>

              {/* Date(s) */}
              {editingItem ? (
                <div>
                  <label style={labelStyle}>{t('admin.schedulesView.selectDateLabel')}: <span style={{ color: '#ef4444' }}>*</span></label>
                  <div style={{ marginTop: '4px' }}>
                    <DatePicker value={workDate} onChange={e => setWorkDate(e.target.value)} />
                  </div>
                </div>
              ) : (
                <div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <label style={labelStyle}>{t('admin.schedulesView.quickWeekDaysHint')}</label>
                    <button
                      type="button"
                      onClick={selectAllWeekDays}
                      style={{
                        background: 'none', border: 'none', color: THEME.forest,
                        fontSize: '11.5px', fontWeight: 700, cursor: 'pointer', textDecoration: 'underline'
                      }}
                    >
                      {t('admin.schedulesView.allWeekBtn')}
                    </button>
                  </div>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: '5px', marginTop: '6px' }}>
                    {weekDays.map(d => {
                      const active = selectedDates.includes(d.ymd);
                      return (
                        <button
                          key={d.ymd}
                          type="button"
                          onClick={() => toggleDateSelection(d.ymd)}
                          style={{
                            padding: '6px 4px', borderRadius: '7px', cursor: 'pointer', textAlign: 'center',
                            border: active ? `1.5px solid ${THEME.forest}` : '1px solid #cbd5e1',
                            backgroundColor: active ? THEME.lightFoam : '#fff',
                            color: active ? THEME.forest : THEME.slateBody,
                            fontSize: '11px', fontWeight: 700
                          }}
                        >
                          <div>{d.dayLabel}</div>
                          <div style={{ fontSize: '10px', opacity: 0.85 }}>{d.shortDate}</div>
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}

              {/* Status */}
              <div>
                <label style={labelStyle}>{t('admin.schedulesView.statusLabel')}:</label>
                <select value={status} onChange={e => setStatus(e.target.value)} style={inputStyle}>
                  <option value="scheduled">{t('admin.schedulesView.statusScheduled')}</option>
                  <option value="completed">{t('admin.schedulesView.statusCompleted')}</option>
                  <option value="absent">{t('admin.schedulesView.statusAbsent')}</option>
                </select>
              </div>

              {/* Note */}
              <div>
                <label style={labelStyle}>{t('admin.schedulesView.noteLabel')}:</label>
                <input
                  type="text"
                  placeholder={t('admin.schedulesView.notePlaceholder')}
                  value={note}
                  onChange={e => setNote(e.target.value)}
                  style={inputStyle}
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '8px', marginTop: '10px' }}>
                <div>
                  {editingItem && (
                    <button
                      type="button"
                      onClick={() => setDeleteTarget(editingItem)}
                      style={{
                        padding: '8px 12px', borderRadius: '6px', border: '1px solid #fecaca',
                        backgroundColor: '#fef2f2', color: '#dc2626', fontSize: '12.5px', fontWeight: 700,
                        cursor: 'pointer', display: 'inline-flex', alignItems: 'center', gap: '5px'
                      }}
                    >
                      <Trash2 size={14} />
                      <span>{t('delete')}</span>
                    </button>
                  )}
                </div>
                <div style={{ display: 'flex', gap: '8px' }}>
                  <button
                    type="button"
                    onClick={() => setShowModal(false)}
                    style={{
                      padding: '8px 14px', borderRadius: '6px', border: '1px solid #cbd5e1',
                      color: '#475569', fontSize: '13px', cursor: 'pointer', background: '#fff'
                    }}
                  >
                    {t('cancel')}
                  </button>
                  <button
                    type="submit"
                    disabled={submitting}
                    style={{
                      padding: '8px 18px', borderRadius: '6px', backgroundColor: THEME.forest,
                      color: '#ffffff', fontWeight: 700, fontSize: '13px', cursor: 'pointer', border: 'none',
                      opacity: submitting ? 0.7 : 1
                    }}
                  >
                    {submitting ? '...' : (editingItem ? t('update') : t('admin.saveToDb'))}
                  </button>
                </div>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Delete Confirmation Modal */}
      {deleteTarget && (
        <ConfirmDeleteModal
          isOpen={true}
          title={t('admin.schedulesView.confirmDeleteTitle')}
          message={t('admin.schedulesView.confirmDeleteMessage')}
          itemName={`${deleteTarget.shift_name} (${deleteTarget.start_time} - ${deleteTarget.end_time}) • ${deleteTarget.work_date}`}
          onConfirm={confirmDelete}
          onClose={() => setDeleteTarget(null)}
        />
      )}
    </div>
  );
}

export default SchedulesView;
