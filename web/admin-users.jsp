<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="includes/helpers.jspf" %>
<%
    if (session.getAttribute("userId") == null || !"admin".equals(session.getAttribute("userRole"))) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    int adminId = (Integer) session.getAttribute("userId");
    String ctx = request.getContextPath();

    int totalAccounts = 0, regularUsers = 0, adminCount = 0, bannedCount = 0;
    Set<String> deptFilterOptions = new TreeSet<>();
    List<Map<String, String>> usersList = new ArrayList<>();

    try (Connection conn = DBConnection.getConnection()) {
        String sql = "SELECT u.id, u.full_name, u.email, u.department, u.phone, u.role, u.is_banned, u.created_at, " +
            "(SELECT COUNT(*) FROM issues WHERE user_id = u.id) as issue_count " +
            "FROM users u ORDER BY u.created_at DESC";
        ResultSet rs = conn.createStatement().executeQuery(sql);
        while (rs.next()) {
            totalAccounts++;
            String role = rs.getString("role");
            boolean isBanned = rs.getInt("is_banned") == 1;
            if ("admin".equals(role)) adminCount++; else regularUsers++;
            if (isBanned) bannedCount++;

            String dept = rs.getString("department") != null ? rs.getString("department") : "Unspecified";
            if (!dept.isEmpty()) deptFilterOptions.add(dept);

            Map<String, String> m = new HashMap<>();
            int uid = rs.getInt("id");
            m.put("id", String.valueOf(uid));
            m.put("ref", String.format("#%04d", uid));
            m.put("name", rs.getString("full_name"));
            m.put("email", rs.getString("email"));
            m.put("department", dept);
            m.put("phone", rs.getString("phone") != null ? rs.getString("phone") : "");
            m.put("role", role);
            m.put("banned", isBanned ? "1" : "0");
            m.put("accessState", isBanned ? "Banned" : ("admin".equals(role) ? "Admin" : "Active User"));
            m.put("issueCount", String.valueOf(rs.getInt("issue_count")));
            m.put("joined", ccDateStr(rs.getTimestamp("created_at")));
            usersList.add(m);
        }
    } catch (Exception e) { e.printStackTrace(); }

    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Users &amp; Access Governance — CampusCare Admin</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/admin-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Users & Access"/>
            <jsp:param name="sectionLabel" value="Admin Operations"/>
        </jsp:include>

        <main class="cc-page-container">
            <div class="cc-page-head">
                <div>
                    <h1>User Management &amp; Access Governance</h1>
                    <p>Review registered student, faculty, and administrator accounts and enforce spam policies.</p>
                </div>
                <div class="cc-page-actions">
                    <a href="<%= ctx %>/admin-dashboard.jsp" class="cc-btn cc-btn-outline">
                        <i class="fas fa-arrow-left"></i> Command Center
                    </a>
                </div>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <!-- Bento KPI Row -->
            <div class="cc-kpi-row" style="margin-bottom:1.125rem;">
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Total Accounts</span>
                        <span class="cc-kpi-icon navy"><i class="fas fa-users"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= totalAccounts %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Students &amp; Faculty</span>
                        <span class="cc-kpi-icon blue"><i class="fas fa-user-graduate"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= regularUsers %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Administrators</span>
                        <span class="cc-kpi-icon green"><i class="fas fa-user-shield"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= adminCount %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Restricted / Banned</span>
                        <span class="cc-kpi-icon red"><i class="fas fa-user-slash"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= bannedCount %></div>
                </div>
            </div>

            <!-- Users Table Card -->
            <section class="cc-card">
                <div class="cc-card-header">
                    <div>
                        <div class="cc-card-title"><i class="fas fa-address-book"></i> Registered Campus Directory</div>
                        <div class="cc-card-subtitle">Search accounts, filter by department or access state, and manage privileges</div>
                    </div>
                </div>

                <% if (!usersList.isEmpty()) { %>
                <div class="cc-toolbar">
                    <div class="cc-input-wrap cc-input-icon-left cc-search-box">
                        <i class="fas fa-search cc-input-prefix-icon"></i>
                        <input type="search" id="userSearch" class="cc-input" placeholder="Search name, email, department, or ID...">
                    </div>
                    <select id="userAccessFilter" class="cc-select cc-filter-select" aria-label="Filter by role or status">
                        <option value="all">All Accounts</option>
                        <option value="Active User">Active Users</option>
                        <option value="Banned">Banned</option>
                        <option value="Admin">Administrators</option>
                    </select>
                    <select id="userDeptFilter" class="cc-select cc-filter-select" aria-label="Filter by department">
                        <option value="all">All Departments</option>
                        <% for (String dOpt : deptFilterOptions) { %>
                            <option value="<%= ccEsc(dOpt) %>"><%= ccEsc(dOpt) %></option>
                        <% } %>
                    </select>
                    <button type="button" id="userResetBtn" class="cc-btn cc-btn-ghost cc-btn-sm">
                        <i class="fas fa-rotate-left"></i> Reset
                    </button>
                </div>
                <% } %>

                <% if (usersList.isEmpty()) { %>
                    <div class="cc-empty">
                        <div class="cc-empty-icon"><i class="fas fa-users"></i></div>
                        <h3>No users registered yet</h3>
                    </div>
                <% } else { %>
                    <div class="cc-table-wrap cc-desktop-table-only">
                        <table class="cc-table">
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>Member</th>
                                    <th>Department</th>
                                    <th>Phone</th>
                                    <th>Access &amp; Role</th>
                                    <th>Issues</th>
                                    <th>Joined</th>
                                    <th style="text-align:right;">Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, String> u : usersList) {
                                    int uid = Integer.parseInt(u.get("id"));
                                    String uRole = u.get("role");
                                    boolean isBanned = "1".equals(u.get("banned"));
                                    String searchBlob = u.get("ref") + " " + u.get("name") + " " + u.get("email") + " " + u.get("department") + " " + uRole;
                                %>
                                <tr class="admin-user-row"
                                    data-search="<%= ccEsc(searchBlob) %>"
                                    data-access="<%= ccEsc(u.get("accessState")) %>"
                                    data-department="<%= ccEsc(u.get("department")) %>">
                                    <td><span class="cc-mono" style="font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(u.get("ref")) %></span></td>
                                    <td>
                                        <span style="font-weight:600;display:block;"><%= ccEsc(u.get("name")) %></span>
                                        <span style="font-size:0.775rem;color:var(--cc-text-secondary);"><%= ccEsc(u.get("email")) %></span>
                                    </td>
                                    <td><span class="cc-tag"><%= ccEsc(u.get("department")) %></span></td>
                                    <td style="font-size:0.85rem;">
                                        <% if (!u.get("phone").isEmpty()) { %>
                                            <a href="tel:<%= ccEsc(u.get("phone")) %>"><%= ccEsc(u.get("phone")) %></a>
                                        <% } else { %>
                                            <span style="color:var(--cc-text-muted);">—</span>
                                        <% } %>
                                    </td>
                                    <td>
                                        <% if (isBanned) { %>
                                            <span class="cc-tag cc-tag-danger" style="margin-right:0.25rem;">BANNED</span>
                                        <% } %>
                                        <span class="cc-tag <%= "admin".equals(uRole) ? "cc-tag-navy" : "cc-tag-blue" %>">
                                            <%= ccEsc(uRole.toUpperCase()) %>
                                        </span>
                                    </td>
                                    <td class="cc-tabular" style="font-weight:700;color:var(--cc-navy);"><%= ccEsc(u.get("issueCount")) %></td>
                                    <td class="cc-tabular" style="font-size:0.8125rem;color:var(--cc-text-secondary);"><%= ccEsc(u.get("joined")) %></td>
                                    <td style="text-align:right;">
                                        <% if ("admin".equals(uRole)) { %>
                                            <span class="cc-tag">Protected</span>
                                        <% } else if (uid == adminId) { %>
                                            <span class="cc-tag cc-tag-navy">Current Session</span>
                                        <% } else { %>
                                            <div style="display:inline-flex;gap:0.4rem;">
                                                <form id="banUserForm_<%= uid %>" action="<%= ctx %>/AdminUserStatusServlet" method="post" style="display:inline;">
                                                    <jsp:include page="includes/csrf-field.jsp"/>
                                                    <input type="hidden" name="userId" value="<%= uid %>">
                                                    <input type="hidden" name="action" value="<%= isBanned ? "unban" : "ban" %>">
                                                    <button type="button" class="cc-btn <%= isBanned ? "cc-btn-tonal" : "cc-btn-outline" %> cc-btn-sm"
                                                        onclick="openBanModal(this)"
                                                        data-id="<%= uid %>"
                                                        data-action="<%= isBanned ? "unban" : "ban" %>"
                                                        data-name="<%= ccEsc(u.get("name")) %>"
                                                        title="<%= isBanned ? "Restore user access" : "Ban user" %>">
                                                        <i class="fas <%= isBanned ? "fa-user-check" : "fa-ban" %>"></i>
                                                        <%= isBanned ? "Unban" : "Ban" %>
                                                    </button>
                                                </form>
                                                <form id="deleteUserForm_<%= uid %>" action="<%= ctx %>/DeleteUserServlet" method="post" style="display:inline;">
                                                    <jsp:include page="includes/csrf-field.jsp"/>
                                                    <input type="hidden" name="userId" value="<%= uid %>">
                                                    <button type="button" class="cc-btn cc-btn-danger cc-btn-sm"
                                                        onclick="openDeleteUserModal(this)"
                                                        data-id="<%= uid %>"
                                                        data-name="<%= ccEsc(u.get("name")) %>"
                                                        title="Delete account">
                                                        <i class="fas fa-trash-alt"></i>
                                                    </button>
                                                </form>
                                            </div>
                                        <% } %>
                                    </td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>

                    <!-- Mobile Cards -->
                    <div class="cc-mobile-cards">
                        <% for (Map<String, String> u : usersList) {
                            int uid = Integer.parseInt(u.get("id"));
                            String uRole = u.get("role");
                            boolean isBanned = "1".equals(u.get("banned"));
                        %>
                        <div class="cc-mobile-item admin-user-card">
                            <div class="cc-mobile-item-head">
                                <div>
                                    <span class="cc-mono" style="font-size:0.75rem;font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(u.get("ref")) %> &bull; <%= ccEsc(u.get("department")) %></span>
                                    <strong style="display:block;font-size:0.925rem;"><%= ccEsc(u.get("name")) %></strong>
                                    <span style="font-size:0.775rem;color:var(--cc-text-secondary);"><%= ccEsc(u.get("email")) %></span>
                                </div>
                                <span class="cc-tag <%= isBanned ? "cc-tag-danger" : ("admin".equals(uRole) ? "cc-tag-navy" : "cc-tag-blue") %>">
                                    <%= isBanned ? "BANNED" : uRole.toUpperCase() %>
                                </span>
                            </div>
                            <div class="cc-mobile-item-grid">
                                <div><strong style="color:var(--cc-text);">Complaints:</strong> <%= ccEsc(u.get("issueCount")) %></div>
                                <div><strong style="color:var(--cc-text);">Joined:</strong> <%= ccEsc(u.get("joined")) %></div>
                            </div>
                            <% if (!"admin".equals(uRole) && uid != adminId) { %>
                            <div class="cc-mobile-item-actions">
                                <button type="button" class="cc-btn <%= isBanned ? "cc-btn-tonal" : "cc-btn-outline" %> cc-btn-sm" style="flex:1;"
                                    onclick="openBanModal(this)"
                                    data-id="<%= uid %>"
                                    data-action="<%= isBanned ? "unban" : "ban" %>"
                                    data-name="<%= ccEsc(u.get("name")) %>">
                                    <i class="fas <%= isBanned ? "fa-user-check" : "fa-ban" %>"></i> <%= isBanned ? "Unban User" : "Ban User" %>
                                </button>
                                <button type="button" class="cc-btn cc-btn-danger cc-btn-sm"
                                    onclick="openDeleteUserModal(this)"
                                    data-id="<%= uid %>"
                                    data-name="<%= ccEsc(u.get("name")) %>">
                                    <i class="fas fa-trash-alt"></i>
                                </button>
                            </div>
                            <% } %>
                        </div>
                        <% } %>
                    </div>

                    <div id="userAdminEmptyFilter" class="cc-empty" style="display:none;">
                        <div class="cc-empty-icon"><i class="fas fa-filter-circle-xmark"></i></div>
                        <h3>No matching accounts</h3>
                        <p>Try clearing your search or access filters.</p>
                    </div>

                    <div class="cc-pagination">
                        <span id="userAdminPageInfo" class="cc-tabular"></span>
                        <div id="userAdminPageBtns" class="cc-page-btns"></div>
                    </div>
                <% } %>
            </section>
        </main>
    </div>
</div>

<!-- Ban / Unban Modal -->
<div class="cc-modal-backdrop" id="banUserModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="banUserHeading">
        <div class="cc-modal-header">
            <h3 id="banUserHeading"><i class="fas fa-user-shield"></i> Manage User Access</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('banUserModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p id="banUserMsg" style="font-size:0.9rem;color:var(--cc-text-secondary);"></p>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('banUserModal')">Cancel</button>
                <button type="button" class="cc-btn cc-btn-primary" id="banConfirmBtn" onclick="confirmBanUser()">Confirm</button>
            </div>
        </div>
    </div>
</div>

<!-- Delete User Modal -->
<div class="cc-modal-backdrop" id="deleteUserModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="deleteUserHeading">
        <div class="cc-modal-header">
            <h3 id="deleteUserHeading"><i class="fas fa-triangle-exclamation" style="color:var(--cc-danger);"></i> Delete User Account</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('deleteUserModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p id="deleteUserMsg" style="font-size:0.9rem;color:var(--cc-text-secondary);"></p>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('deleteUserModal')">Cancel</button>
                <button type="button" class="cc-btn cc-btn-danger-solid" onclick="confirmDeleteUser()">
                    <i class="fas fa-trash-alt"></i> Delete Permanently
                </button>
            </div>
        </div>
    </div>
</div>

<script>
var targetUserId = null;

document.addEventListener('DOMContentLoaded', function() {
    if (document.querySelector('.admin-user-row')) {
        CampusCare.initDataView({
            rowSelector: '.admin-user-row',
            cardSelector: '.admin-user-card',
            searchId: 'userSearch',
            filters: [
                { id: 'userAccessFilter', attr: 'access' },
                { id: 'userDeptFilter', attr: 'department' }
            ],
            resetId: 'userResetBtn',
            emptyId: 'userAdminEmptyFilter',
            infoId: 'userAdminPageInfo',
            pageBtnsId: 'userAdminPageBtns',
            pageSize: 10
        });
    }
});

function openBanModal(btn) {
    var d = btn.dataset;
    targetUserId = d.id;
    var isBan = d.action === 'ban';
    document.getElementById('banUserMsg').textContent = isBan
        ? ('Restrict "' + d.name + '" from signing in and submitting complaints?')
        : ('Restore access for "' + d.name + '"?');

    var confirmBtn = document.getElementById('banConfirmBtn');
    confirmBtn.className = isBan ? 'cc-btn cc-btn-danger-solid' : 'cc-btn cc-btn-primary';
    confirmBtn.textContent = isBan ? 'Yes, Ban User' : 'Yes, Unban User';
    CampusCare.openModal('banUserModal');
}

function confirmBanUser() {
    if (targetUserId) {
        document.getElementById('banUserForm_' + targetUserId).submit();
    }
}

function openDeleteUserModal(btn) {
    var d = btn.dataset;
    targetUserId = d.id;
    document.getElementById('deleteUserMsg').textContent =
        'Permanently delete user "' + d.name + '" and their associated complaint records? This cannot be undone.';
    CampusCare.openModal('deleteUserModal');
}

function confirmDeleteUser() {
    if (targetUserId) {
        document.getElementById('deleteUserForm_' + targetUserId).submit();
    }
}
</script>
</body>
</html>
