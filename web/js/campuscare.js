/* ============================================================================
   CampusCare Shared UI Controller v2.0
   ============================================================================ */
(function (window, document) {
    'use strict';

    var CampusCare = {};

    /* ── Escape HTML safely ── */
    CampusCare.escapeHtml = function (str) {
        if (str === null || str === undefined) return '';
        return String(str)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;')
            .replace(/'/g, '&#39;');
    };

    /* ── Toast Stack ── */
    CampusCare.toast = function (message, type) {
        if (!message) return;
        var stack = document.getElementById('ccToastStack');
        if (!stack) {
            stack = document.createElement('div');
            stack.id = 'ccToastStack';
            stack.className = 'cc-toast-stack';
            stack.setAttribute('aria-live', 'polite');
            document.body.appendChild(stack);
        }
        var toast = document.createElement('div');
        toast.className = 'cc-toast ' + (type === 'error' ? 'error' : 'success');
        var iconClass = type === 'error' ? 'fa-circle-exclamation' : 'fa-circle-check';
        var iconColor = type === 'error' ? '#DC4545' : '#16A36A';
        toast.innerHTML =
            '<i class="fas ' + iconClass + '" style="color:' + iconColor + ';"></i>' +
            '<span>' + CampusCare.escapeHtml(message) + '</span>' +
            '<button type="button" class="cc-toast-close" aria-label="Dismiss">' +
            '<i class="fas fa-times"></i></button>';
        toast.querySelector('.cc-toast-close').addEventListener('click', function () {
            toast.remove();
        });
        stack.appendChild(toast);
        setTimeout(function () {
            if (toast.parentNode) toast.remove();
        }, 5200);
    };

    /* ── Modals ── */
    CampusCare.openModal = function (id) {
        var el = document.getElementById(id);
        if (!el) return;
        el.classList.add('open');
        el.setAttribute('aria-hidden', 'false');
        var focusTarget = el.querySelector('button, input, select, textarea');
        if (focusTarget) setTimeout(function () { focusTarget.focus(); }, 40);
    };

    CampusCare.closeModal = function (id) {
        var el = document.getElementById(id);
        if (!el) return;
        el.classList.remove('open');
        el.setAttribute('aria-hidden', 'true');
    };

    CampusCare.closeAllModals = function () {
        document.querySelectorAll('.cc-modal-backdrop.open').forEach(function (el) {
            el.classList.remove('open');
            el.setAttribute('aria-hidden', 'true');
        });
    };

    /* ── Password visibility & strength ── */
    CampusCare.togglePassword = function (inputId, btn) {
        var input = document.getElementById(inputId);
        if (!input) return;
        var icon = btn.querySelector('i');
        if (input.type === 'password') {
            input.type = 'text';
            if (icon) icon.classList.replace('fa-eye', 'fa-eye-slash');
            btn.setAttribute('aria-label', 'Hide password');
        } else {
            input.type = 'password';
            if (icon) icon.classList.replace('fa-eye-slash', 'fa-eye');
            btn.setAttribute('aria-label', 'Show password');
        }
    };

    CampusCare.checkPasswordStrength = function (input, hintId) {
        var hint = document.getElementById(hintId);
        if (!hint) return;
        var val = input.value || '';
        if (!val.length) {
            hint.innerHTML = '';
            return;
        }
        var rules = [
            { ok: val.length >= 6, text: '6+ chars' },
            { ok: /[A-Z]/.test(val), text: '1 uppercase (A-Z)' },
            { ok: /[0-9]/.test(val), text: '1 number (0-9)' }
        ];
        hint.innerHTML = '<div class="cc-pw-rules">' + rules.map(function (r) {
            return '<span class="cc-pw-rule ' + (r.ok ? 'ok' : 'bad') + '">' +
                '<i class="fas ' + (r.ok ? 'fa-check-circle' : 'fa-circle-xmark') + '"></i>' +
                r.text + '</span>';
        }).join('') + '</div>';
    };

    /* ── Complaint Status Badge & Timeline Builder ── */
    CampusCare.statusBadgeHtml = function (status) {
        var s = status || 'Pending';
        var cls = 'cc-status-pending';
        if (s === 'Assigned') cls = 'cc-status-assigned';
        else if (s === 'In Progress') cls = 'cc-status-progress';
        else if (s === 'Resolved') cls = 'cc-status-resolved';
        else if (s === 'Rejected') cls = 'cc-status-rejected';
        return '<span class="cc-badge ' + cls + '"><span class="cc-badge-dot"></span>' +
            CampusCare.escapeHtml(s) + '</span>';
    };

    CampusCare.buildTimelineHtml = function (data) {
        var status = data.status || 'Pending';
        var created = data.created || 'Recorded';
        var updated = data.updated || created;
        var hasTech = !!(data.techName && data.techName.trim());

        if (status === 'Rejected') {
            return '<div class="cc-timeline">' +
                '<div class="cc-timeline-step done"><div class="cc-timeline-node"><i class="fas fa-check"></i></div>' +
                '<div class="cc-timeline-content"><strong>Complaint Submitted</strong><span>' + CampusCare.escapeHtml(created) + '</span></div></div>' +
                '<div class="cc-timeline-step rejected"><div class="cc-timeline-node"><i class="fas fa-times"></i></div>' +
                '<div class="cc-timeline-content"><strong>Request Rejected</strong><span>' + CampusCare.escapeHtml(updated) +
                (data.remark ? ' — ' + CampusCare.escapeHtml(data.remark) : '') + '</span></div></div>' +
                '</div>';
        }

        var stepAssigned = (status === 'Assigned' || status === 'In Progress' || status === 'Resolved' || hasTech);
        var stepProgress = (status === 'In Progress' || status === 'Resolved');
        var stepResolved = (status === 'Resolved');

        var steps = [
            {
                state: 'done',
                icon: 'fa-check',
                title: 'Complaint Submitted',
                sub: created
            },
            {
                state: stepProgress || stepResolved ? 'done' : (status === 'Assigned' || hasTech ? 'current' : ''),
                icon: stepProgress || stepResolved ? 'fa-check' : 'fa-user-gear',
                title: 'Technician Assigned',
                sub: hasTech ? data.techName + (data.techPhone ? ' (' + data.techPhone + ')' : '') : 'Awaiting admin dispatch'
            },
            {
                state: stepResolved ? 'done' : (status === 'In Progress' ? 'current' : ''),
                icon: stepResolved ? 'fa-check' : 'fa-wrench',
                title: 'Maintenance In Progress',
                sub: status === 'In Progress' ? 'Updated ' + updated : (stepResolved ? 'Work completed' : 'Pending inspection')
            },
            {
                state: stepResolved ? 'done' : '',
                icon: stepResolved ? 'fa-check-double' : 'fa-flag-checkered',
                title: 'Resolved & Verified',
                sub: stepResolved ? ('Completed ' + updated) : 'Awaiting completion'
            }
        ];

        return '<div class="cc-timeline">' + steps.map(function (st) {
            return '<div class="cc-timeline-step ' + st.state + '">' +
                '<div class="cc-timeline-node"><i class="fas ' + st.icon + '"></i></div>' +
                '<div class="cc-timeline-content"><strong>' + CampusCare.escapeHtml(st.title) + '</strong>' +
                '<span>' + CampusCare.escapeHtml(st.sub) + '</span></div></div>';
        }).join('') + '</div>';
    };

    /* ── Shared Search, Filter & Pagination Controller ── */
    CampusCare.initDataView = function (cfg) {
        var tableRows = Array.prototype.slice.call(document.querySelectorAll(cfg.rowSelector));
        var mobileCards = cfg.cardSelector ? Array.prototype.slice.call(document.querySelectorAll(cfg.cardSelector)) : [];
        var searchInput = cfg.searchId ? document.getElementById(cfg.searchId) : null;
        var emptyEl = cfg.emptyId ? document.getElementById(cfg.emptyId) : null;
        var infoEl = cfg.infoId ? document.getElementById(cfg.infoId) : null;
        var pageBtnsEl = cfg.pageBtnsId ? document.getElementById(cfg.pageBtnsId) : null;
        var resetBtn = cfg.resetId ? document.getElementById(cfg.resetId) : null;
        var pageSize = cfg.pageSize || 8;
        var currentPage = 1;

        var filterEls = (cfg.filters || []).map(function (f) {
            return { el: document.getElementById(f.id), attr: f.attr };
        }).filter(function (f) { return !!f.el; });

        function apply() {
            var q = searchInput ? searchInput.value.trim().toLowerCase() : '';
            var matchedIndices = [];

            tableRows.forEach(function (row, idx) {
                var text = (row.getAttribute('data-search') || row.textContent || '').toLowerCase();
                var ok = !q || text.indexOf(q) !== -1;
                if (ok) {
                    for (var i = 0; i < filterEls.length; i++) {
                        var val = filterEls[i].el.value;
                        if (val && val !== 'all') {
                            var rowVal = (row.getAttribute('data-' + filterEls[i].attr) || '').trim();
                            if (rowVal.toLowerCase() !== val.toLowerCase()) {
                                ok = false;
                                break;
                            }
                        }
                    }
                }
                if (ok) matchedIndices.push(idx);
            });

            var total = matchedIndices.length;
            var totalPages = Math.max(1, Math.ceil(total / pageSize));
            if (currentPage > totalPages) currentPage = totalPages;

            var start = (currentPage - 1) * pageSize;
            var end = Math.min(start + pageSize, total);
            var visibleSet = {};
            for (var k = start; k < end; k++) {
                visibleSet[matchedIndices[k]] = true;
            }

            tableRows.forEach(function (row, idx) {
                row.style.display = visibleSet[idx] ? '' : 'none';
            });
            mobileCards.forEach(function (card, idx) {
                card.style.display = visibleSet[idx] ? '' : 'none';
            });

            if (emptyEl) {
                emptyEl.style.display = total === 0 && tableRows.length > 0 ? 'block' : 'none';
            }
            if (infoEl) {
                infoEl.textContent = total === 0
                    ? 'Showing 0 results'
                    : ('Showing ' + (start + 1) + '–' + end + ' of ' + total + ' items');
            }
            if (pageBtnsEl) {
                renderPagination(totalPages);
            }
        }

        function renderPagination(totalPages) {
            pageBtnsEl.innerHTML = '';
            if (totalPages <= 1) return;

            var prev = document.createElement('button');
            prev.type = 'button';
            prev.className = 'cc-page-btn';
            prev.disabled = currentPage === 1;
            prev.innerHTML = '<i class="fas fa-chevron-left"></i>';
            prev.setAttribute('aria-label', 'Previous page');
            prev.addEventListener('click', function () { currentPage--; apply(); });
            pageBtnsEl.appendChild(prev);

            for (var p = 1; p <= totalPages; p++) {
                (function (pageNum) {
                    var btn = document.createElement('button');
                    btn.type = 'button';
                    btn.className = 'cc-page-btn' + (pageNum === currentPage ? ' active' : '');
                    btn.textContent = pageNum;
                    btn.addEventListener('click', function () { currentPage = pageNum; apply(); });
                    pageBtnsEl.appendChild(btn);
                })(p);
            }

            var next = document.createElement('button');
            next.type = 'button';
            next.className = 'cc-page-btn';
            next.disabled = currentPage === totalPages;
            next.innerHTML = '<i class="fas fa-chevron-right"></i>';
            next.setAttribute('aria-label', 'Next page');
            next.addEventListener('click', function () { currentPage++; apply(); });
            pageBtnsEl.appendChild(next);
        }

        if (searchInput) {
            searchInput.addEventListener('input', function () { currentPage = 1; apply(); });
        }
        filterEls.forEach(function (f) {
            f.el.addEventListener('change', function () { currentPage = 1; apply(); });
        });
        if (resetBtn) {
            resetBtn.addEventListener('click', function () {
                if (searchInput) searchInput.value = '';
                filterEls.forEach(function (f) { f.el.value = 'all'; });
                currentPage = 1;
                apply();
            });
        }

        apply();
        return { refresh: apply, setFilter: function (id, value) {
            var el = document.getElementById(id);
            if (el) { el.value = value; currentPage = 1; apply(); }
        }};
    };

    /* ── Global DOM Bindings on Load ── */
    document.addEventListener('DOMContentLoaded', function () {
        var sidebar = document.getElementById('ccSidebar');
        var backdrop = document.getElementById('ccSidebarBackdrop');
        var mobileBtn = document.getElementById('ccMobileMenuBtn');
        var desktopBtn = document.getElementById('ccDesktopSidebarBtn');

        // Restore desktop collapsed preference
        try {
            if (window.innerWidth > 1024 && localStorage.getItem('cc_sidebar_collapsed') === '1') {
                document.body.classList.add('cc-sidebar-collapsed');
            }
        } catch (e) {}

        if (desktopBtn) {
            desktopBtn.addEventListener('click', function () {
                document.body.classList.toggle('cc-sidebar-collapsed');
                try {
                    localStorage.setItem('cc_sidebar_collapsed',
                        document.body.classList.contains('cc-sidebar-collapsed') ? '1' : '0');
                } catch (e) {}
            });
        }

        function closeMobileSidebar() {
            if (sidebar) sidebar.classList.remove('open');
            if (backdrop) backdrop.classList.remove('open');
        }

        if (mobileBtn && sidebar && backdrop) {
            mobileBtn.addEventListener('click', function () {
                sidebar.classList.toggle('open');
                backdrop.classList.toggle('open');
            });
            backdrop.addEventListener('click', closeMobileSidebar);
        }

        // Topbar Popovers (Notifications & Profile Menu)
        var popovers = document.querySelectorAll('.cc-popover');
        document.querySelectorAll('[data-popover-target]').forEach(function (trigger) {
            trigger.addEventListener('click', function (e) {
                e.stopPropagation();
                var targetId = trigger.getAttribute('data-popover-target');
                var target = document.getElementById(targetId);
                var wasOpen = target && target.classList.contains('open');
                popovers.forEach(function (p) { p.classList.remove('open'); });
                if (target && !wasOpen) target.classList.add('open');
            });
        });

        document.addEventListener('click', function (e) {
            popovers.forEach(function (p) {
                if (!p.contains(e.target)) p.classList.remove('open');
            });
        });

        // Backdrop click for modals
        document.querySelectorAll('.cc-modal-backdrop').forEach(function (overlay) {
            overlay.addEventListener('click', function (e) {
                if (e.target === overlay) {
                    overlay.classList.remove('open');
                    overlay.setAttribute('aria-hidden', 'true');
                }
            });
        });

        // Escape key closes popovers, mobile sidebar, and modals
        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape') {
                popovers.forEach(function (p) { p.classList.remove('open'); });
                closeMobileSidebar();
                CampusCare.closeAllModals();
            }
        });
    });

    window.CampusCare = CampusCare;
})(window, document);
