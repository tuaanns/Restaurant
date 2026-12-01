import React, { useState, useMemo } from 'react';
import {
  Search, Plus, Clock, Edit3, Trash2, RotateCcw,
  ChevronLeft, ChevronRight, X, Filter, Users
} from 'lucide-react';
import { useLanguage } from '../../i18n/LanguageContext';

export function computeShiftDurationHours(startTime = '07:00', endTime = '15:00') {
  const [sh = 0, sm = 0] = String(startTime || '00:00').split(':').map(Number);
  const [eh = 0, em = 0] = String(endTime || '00:00').split(':').map(Number);
  if (Number.isNaN(sh) || Number.isNaN(sm) || Number.isNaN(eh) || Number.isNaN(em)) return 0;
  let diffMins = (eh * 60 + em) - (sh * 60 + sm);
  if (diffMins <= 0) diffMins += 24 * 60;
  return Math.round((diffMins / 60) * 10) / 10;
}

export function ShiftsView({
  shifts = [],
  users = [],
  onOpenAddShift,
  onOpenEditShift,
  onDeleteShift,
}) {
  const { t } = useLanguage();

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

  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState('all'); // 'all' | 'active' | 'inactive'
  const [periodFilter, setPeriodFilter] = useState('all'); // 'all' | 'morning' | 'afternoon' | 'fullday'
  const [rowsPerPage, setRowsPerPage] = useState(50);
  const [currentPage, setCurrentPage] = useState(1);
  const [selectedRows, setSelectedRows] = useState([]);

  const isFiltered = useMemo(() => {
    return searchTerm.trim() !== '' || statusFilter !== 'all' || periodFilter !== 'all';
  }, [searchTerm, statusFilter, periodFilter]);

  const handleResetFilters = () => {
    setSearchTerm('');
    setStatusFilter('all');
    setPeriodFilter('all');
    setCurrentPage(1);
    setSelectedRows([]);
  };

  // Đếm số nhân viên đang gán vào ca này
  const getStaffCountForShift = (shiftObj) => {
    const sName = (shiftObj.name || '').toLowerCase().trim();
    const sLabel = `${shiftObj.name || ''} (${shiftObj.start_time || ''} - ${shiftObj.end_time || ''})`.toLowerCase().trim();
    return users.filter(u => {
      const uShift = (u.shift || '').toLowerCase().trim();
      if (!uShift) return false;
      return uShift === sLabel || uShift === sName || (sName && uShift.startsWith(sName + ' (')) || (sName && uShift.includes(sName));
    }).length;
  };

  const filteredShifts = useMemo(() => {
    return shifts.filter(s => {
      if (searchTerm.trim() !== '') {
        const q = searchTerm.toLowerCase().trim();
        const name = (s.name || '').toLowerCase();
        const code = (s.code || '').toLowerCase();
        const desc = (s.description || '').toLowerCase();
        if (!name.includes(q) && !code.includes(q) && !desc.includes(q)) return false;
      }

      if (statusFilter !== 'all') {
        const isActive = s.is_active !== undefined ? Boolean(s.is_active) : true;
        if (statusFilter === 'active' && !isActive) return false;
        if (statusFilter === 'inactive' && isActive) return false;
      }

      if (periodFilter !== 'all') {
        const startHour = Number(String(s.start_time || '07:00').split(':')[0] || 0);
        const dur = computeShiftDurationHours(s.start_time, s.end_time);
        if (periodFilter === 'fullday' && dur < 10) return false;
        if (periodFilter === 'morning' && (startHour >= 12 || dur >= 10)) return false;
        if (periodFilter === 'afternoon' && startHour < 12) return false;
      }

      return true;
    });
  }, [shifts, searchTerm, statusFilter, periodFilter]);

  const totalPages = Math.ceil(filteredShifts.length / rowsPerPage) || 1;
  const paginatedShifts = useMemo(() => {
    const start = (currentPage - 1) * rowsPerPage;
    return filteredShifts.slice(start, start + rowsPerPage);
  }, [filteredShifts, currentPage, rowsPerPage]);

  const handleSelectAll = (e) => {
    if (e.target.checked) {
      setSelectedRows(paginatedShifts.map(s => s.id));
    } else {
      setSelectedRows([]);
    }
  };

  const handleSelectRow = (id) => {
    setSelectedRows(prev => (prev.includes(id) ? prev.filter(x => x !== id) : [...prev, id]));
  };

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
          <h2 style={{ fontSize: '17px', fontWeight: 800, color: THEME.slateDark, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
            <Clock size={18} color={THEME.forest} />
            <span>{t('admin.shiftsView.title')}</span>
          </h2>
          {isFiltered && (
            <button
              onClick={handleResetFilters}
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

        {/* 1. Status Filter */}
        <div style={{ marginBottom: '18px' }}>
          <div style={{ fontSize: '13px', fontWeight: 700, color: THEME.slateDark, marginBottom: '8px' }}>
            {t('admin.shiftsView.statusFilterLabel')}
          </div>
          {[
            { val: 'all', label: t('admin.shiftsView.allStatus') },
            { val: 'active', label: t('admin.shiftsView.activeStatus') },
            { val: 'inactive', label: t('admin.shiftsView.inactiveStatus') },
          ].map(opt => (
            <label key={opt.val} style={{ display: 'flex', alignItems: 'center', gap: '8px', fontSize: '13px', color: THEME.slateBody, cursor: 'pointer', marginBottom: '6px' }}>
              <input
                type="radio"
                name="shiftStatusFilter"
                checked={statusFilter === opt.val}
                onChange={() => { setStatusFilter(opt.val); setCurrentPage(1); }}
                style={{ accentColor: THEME.forest }}
              />
              <span>{opt.label}</span>
            </label>
          ))}
        </div>

        {/* 2. Period Filter */}
        <div style={{ marginBottom: '10px' }}>
          <div style={{ fontSize: '13px', fontWeight: 700, color: THEME.slateDark, marginBottom: '6px' }}>
            {t('admin.shiftsView.periodFilterLabel')}
          </div>
          <select
            value={periodFilter}
            onChange={e => { setPeriodFilter(e.target.value); setCurrentPage(1); }}
            style={{
              width: '100%',
              padding: '8px 10px',
              borderRadius: '8px',
              border: `1px solid ${THEME.border}`,
              fontSize: '12.5px',
              color: THEME.slateDark,
              outline: 'none',
              backgroundColor: '#fff',
              cursor: 'pointer'
            }}
          >
            <option value="all">{t('admin.shiftsView.allPeriods')}</option>
            <option value="morning">{t('admin.shiftsView.morningPeriod')}</option>
            <option value="afternoon">{t('admin.shiftsView.afternoonPeriod')}</option>
            <option value="fullday">{t('admin.shiftsView.fullDayPeriod')}</option>
          </select>
        </div>
      </aside>

      {/* ══════════════ RIGHT MAIN CONTENT ══════════════ */}
      <main style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', gap: '14px' }}>

        {/* Top Action Bar */}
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
          {/* Search Input */}
          <div style={{ position: 'relative', width: '380px', maxWidth: '100%' }}>
            <Search size={16} color={THEME.slateMuted} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)' }} />
            <input
              type="text"
              placeholder={t('admin.shiftsView.searchPlaceholder')}
              value={searchTerm}
              onChange={e => { setSearchTerm(e.target.value); setCurrentPage(1); }}
              style={{
                width: '100%',
                padding: '8.5px 36px 8.5px 36px',
                borderRadius: '8px',
                border: `1px solid ${THEME.border}`,
                fontSize: '13px',
                outline: 'none',
                backgroundColor: '#ffffff',
                transition: 'border-color 0.15s ease'
              }}
              onFocus={e => e.currentTarget.style.borderColor = THEME.forest}
              onBlur={e => e.currentTarget.style.borderColor = THEME.border}
            />
            {searchTerm ? (
              <button
                onClick={() => setSearchTerm('')}
                style={{
                  position: 'absolute', right: '10px', top: '50%', transform: 'translateY(-50%)',
                  background: 'none', border: 'none', color: THEME.slateMuted, cursor: 'pointer', padding: 0
                }}
              >
                <X size={14} />
              </button>
            ) : (
              <Filter size={14} color={THEME.slateMuted} style={{ position: 'absolute', right: '12px', top: '50%', transform: 'translateY(-50%)', opacity: 0.6 }} />
            )}
          </div>

          {/* Add Shift Button */}
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <button
              onClick={onOpenAddShift}
              style={{
                padding: '8.5px 16px',
                borderRadius: '8px',
                backgroundColor: THEME.forest,
                color: '#ffffff',
                border: 'none',
                fontSize: '13px',
                fontWeight: 700,
                cursor: 'pointer',
                display: 'inline-flex',
                alignItems: 'center',
                gap: '6px',
                transition: 'background-color 0.15s ease',
                boxShadow: '0 1px 2px rgba(27,94,32,0.2)'
              }}
              onMouseEnter={e => e.currentTarget.style.backgroundColor = THEME.darkForest}
              onMouseLeave={e => e.currentTarget.style.backgroundColor = THEME.forest}
            >
              <Plus size={15} />
              <span>{t('admin.shiftsView.addShift')}</span>
            </button>
          </div>
        </div>

        {/* Table Card */}
        <div style={{
          backgroundColor: '#ffffff',
          borderRadius: '12px',
          border: `1px solid ${THEME.border}`,
          boxShadow: '0 1px 3px rgba(0,0,0,0.03)',
          overflow: 'hidden'
        }}>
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
                  <th style={{ width: '44px', padding: '12px 14px', textAlign: 'center' }}>
                    <input
                      type="checkbox"
                      checked={paginatedShifts.length > 0 && paginatedShifts.every(s => selectedRows.includes(s.id))}
                      onChange={handleSelectAll}
                      style={{ accentColor: THEME.forest, cursor: 'pointer' }}
                    />
                  </th>
                  <th style={{ padding: '12px 14px' }}>{t('admin.shiftsView.colCode')}</th>
                  <th style={{ padding: '12px 14px' }}>{t('admin.shiftsView.colName')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.shiftsView.colStartTime')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.shiftsView.colEndTime')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.shiftsView.colDuration')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('admin.shiftsView.colStaffCount')}</th>
                  <th style={{ padding: '12px 14px' }}>{t('admin.shiftsView.colDescription')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('status')}</th>
                  <th style={{ padding: '12px 14px', textAlign: 'center' }}>{t('actions')}</th>
                </tr>
              </thead>

              <tbody>
                {/* Summary Row */}
                <tr style={{
                  backgroundColor: '#ffffff',
                  borderBottom: `1px solid ${THEME.border}`,
                  fontWeight: 700,
                  color: THEME.slateDark,
                  fontSize: '12.5px'
                }}>
                  <td style={{ padding: '10px 14px', textAlign: 'center' }}>—</td>
                  <td style={{ padding: '10px 14px', color: THEME.forest }}>
                    {filteredShifts.length} {t('admin.shiftsView.summaryCount')}
                  </td>
                  <td style={{ padding: '10px 14px', color: THEME.slateMuted }}>
                    {isFiltered ? t('admin.filtered') : t('admin.shiftsView.allShiftsLabel')}
                  </td>
                  <td style={{ padding: '10px 14px', textAlign: 'center' }}>—</td>
                  <td style={{ padding: '10px 14px', textAlign: 'center' }}>—</td>
                  <td style={{ padding: '10px 14px', textAlign: 'center' }}>—</td>
                  <td style={{ padding: '10px 14px', textAlign: 'center', color: THEME.forest }}>
                    {users.length} {t('admin.shiftsView.staffUnit')}
                  </td>
                  <td style={{ padding: '10px 14px' }}>—</td>
                  <td style={{ padding: '10px 14px', textAlign: 'center', color: '#059669' }}>
                    {filteredShifts.filter(s => s.is_active !== undefined ? Boolean(s.is_active) : true).length} {t('admin.shiftsView.activeSummary')}
                  </td>
                  <td style={{ padding: '10px 14px', textAlign: 'center' }}>—</td>
                </tr>

                {/* Data rows */}
                {paginatedShifts.map(s => {
                  const isSelected = selectedRows.includes(s.id);
                  const isActive = s.is_active !== undefined ? Boolean(s.is_active) : true;
                  const durationHrs = computeShiftDurationHours(s.start_time, s.end_time);
                  const staffCount = getStaffCountForShift(s);

                  return (
                    <tr
                      key={s.id}
                      style={{
                        borderBottom: `1px solid ${THEME.border}`,
                        backgroundColor: isSelected ? '#f0fdf4' : 'transparent',
                        transition: 'background-color 0.12s ease'
                      }}
                      onMouseEnter={e => { if (!isSelected) e.currentTarget.style.backgroundColor = '#fafafa'; }}
                      onMouseLeave={e => { if (!isSelected) e.currentTarget.style.backgroundColor = 'transparent'; }}
                    >
                      <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                        <input
                          type="checkbox"
                          checked={isSelected}
                          onChange={() => handleSelectRow(s.id)}
                          style={{ accentColor: THEME.forest, cursor: 'pointer' }}
                        />
                      </td>

                      <td style={{ padding: '11px 14px' }}>
                        <span style={{
                          fontFamily: 'monospace',
                          color: THEME.forest,
                          fontSize: '12px',
                          fontWeight: 700,
                          backgroundColor: THEME.lightFoam,
                          padding: '2px 8px',
                          borderRadius: '6px'
                        }}>
                          {s.code}
                        </span>
                      </td>

                      <td style={{ padding: '11px 14px', fontWeight: 700, color: THEME.slateDark, fontSize: '13.5px' }}>
                        {s.name}
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center', fontWeight: 700, color: '#0284c7' }}>
                        {s.start_time}
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center', fontWeight: 700, color: '#d97706' }}>
                        {s.end_time}
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                        <span style={{
                          padding: '2px 8px',
                          borderRadius: '12px',
                          fontSize: '11.5px',
                          fontWeight: 700,
                          backgroundColor: '#f1f5f9',
                          color: '#334155'
                        }}>
                          {durationHrs} {t('admin.shiftsView.hoursUnit')}
                        </span>
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                        <span style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: '4px',
                          padding: '2px 8px',
                          borderRadius: '12px',
                          fontSize: '11.5px',
                          fontWeight: 700,
                          backgroundColor: staffCount > 0 ? '#eff6ff' : '#f8fafc',
                          color: staffCount > 0 ? '#1d4ed8' : THEME.slateMuted
                        }}>
                          <Users size={11} />
                          {staffCount}
                        </span>
                      </td>

                      <td style={{ padding: '11px 14px', color: THEME.slateMuted, fontSize: '12.5px' }}>
                        {s.description || '—'}
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center' }}>
                        <span style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          padding: '2px 8px',
                          borderRadius: '12px',
                          fontSize: '11.5px',
                          fontWeight: 600,
                          backgroundColor: isActive ? '#ecfdf5' : '#fef2f2',
                          color: isActive ? '#059669' : '#dc2626'
                        }}>
                          {isActive ? t('admin.shiftsView.activeStatus') : t('admin.shiftsView.inactiveStatus')}
                        </span>
                      </td>

                      <td style={{ padding: '11px 14px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                        <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px' }}>
                          <button
                            onClick={() => onOpenEditShift(s)}
                            title={t('edit')}
                            style={{
                              padding: '6px',
                              borderRadius: '6px',
                              color: THEME.forest,
                              backgroundColor: THEME.lightFoam,
                              border: 'none',
                              cursor: 'pointer',
                              display: 'inline-flex',
                              alignItems: 'center',
                              justifyContent: 'center',
                              transition: 'all 0.12s ease'
                            }}
                            onMouseEnter={e => e.currentTarget.style.backgroundColor = '#c8e6c9'}
                            onMouseLeave={e => e.currentTarget.style.backgroundColor = THEME.lightFoam}
                          >
                            <Edit3 size={14} />
                          </button>

                          <button
                            onClick={() => onDeleteShift(s)}
                            title={t('delete')}
                            style={{
                              padding: '6px',
                              borderRadius: '6px',
                              color: THEME.danger,
                              backgroundColor: THEME.dangerBg,
                              border: 'none',
                              cursor: 'pointer',
                              display: 'inline-flex',
                              alignItems: 'center',
                              justifyContent: 'center',
                              transition: 'all 0.12s ease'
                            }}
                            onMouseEnter={e => e.currentTarget.style.backgroundColor = '#fecaca'}
                            onMouseLeave={e => e.currentTarget.style.backgroundColor = THEME.dangerBg}
                          >
                            <Trash2 size={14} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}

                {filteredShifts.length === 0 && (
                  <tr>
                    <td colSpan={10} style={{ padding: '60px 20px', textAlign: 'center', color: THEME.slateMuted }}>
                      <Clock size={36} color="#cbd5e1" style={{ margin: '0 auto 10px', display: 'block' }} />
                      <p style={{ margin: 0, fontSize: '14px', fontWeight: 600 }}>{t('admin.shiftsView.emptyTitle')}</p>
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>

          {/* Pagination Footer */}
          <div style={{
            padding: '12px 16px',
            borderTop: `1px solid ${THEME.border}`,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            fontSize: '13px',
            color: THEME.slateBody
          }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <select
                value={rowsPerPage}
                onChange={e => {
                  setRowsPerPage(Number(e.target.value));
                  setCurrentPage(1);
                }}
                style={{
                  padding: '5px 10px',
                  borderRadius: '6px',
                  border: `1px solid ${THEME.border}`,
                  backgroundColor: '#ffffff',
                  fontSize: '12.5px',
                  color: THEME.slateDark,
                  cursor: 'pointer',
                  outline: 'none'
                }}
              >
                <option value={10}>10</option>
                <option value={20}>20</option>
                <option value={50}>50</option>
                <option value={100}>100</option>
              </select>
              <span style={{ color: THEME.slateMuted }}>{t('rows')}</span>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                <button
                  onClick={() => setCurrentPage(p => Math.max(1, p - 1))}
                  disabled={currentPage <= 1}
                  style={{
                    width: '30px',
                    height: '30px',
                    borderRadius: '6px',
                    border: `1px solid ${THEME.border}`,
                    backgroundColor: '#ffffff',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    cursor: currentPage <= 1 ? 'not-allowed' : 'pointer',
                    color: currentPage <= 1 ? '#cbd5e1' : THEME.slateDark
                  }}
                >
                  <ChevronLeft size={16} />
                </button>
                <button
                  onClick={() => setCurrentPage(p => Math.min(totalPages, p + 1))}
                  disabled={currentPage >= totalPages}
                  style={{
                    width: '30px',
                    height: '30px',
                    borderRadius: '6px',
                    border: `1px solid ${THEME.border}`,
                    backgroundColor: '#ffffff',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    cursor: currentPage >= totalPages ? 'not-allowed' : 'pointer',
                    color: currentPage >= totalPages ? '#cbd5e1' : THEME.slateDark
                  }}
                >
                  <ChevronRight size={16} />
                </button>
              </div>

              <span style={{ color: THEME.slateMuted }}>
                {filteredShifts.length === 0
                  ? `0 - 0 ${t('admin.customersView.inTotal')} 0`
                  : `${(currentPage - 1) * rowsPerPage + 1} - ${Math.min(currentPage * rowsPerPage, filteredShifts.length)} ${t('admin.customersView.inTotal')} ${filteredShifts.length}`}
              </span>
            </div>
          </div>
        </div>

      </main>
    </div>
  );
}

export default ShiftsView;
