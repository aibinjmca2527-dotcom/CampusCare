<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="includes/helpers.jspf" %>
<%!
    private static String jsStr(String s) {
        if (s == null) return "''";
        return "'" + s.replace("\\", "\\\\")
                .replace("'", "\\'")
                .replace("<", "\\u003c")
                .replace(">", "\\u003e")
                .replace("\n", " ")
                .replace("\r", "") + "'";
    }
%>
<%
    if (session.getAttribute("userId") == null || !"admin".equals(session.getAttribute("userRole"))) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    String ctx = request.getContextPath();

    int totalIssues = 0, pendingIssues = 0, assignedIssues = 0, progressIssues = 0, resolvedIssues = 0, rejectedIssues = 0;
    double avgRating = 0.0;
    int ratedCount = 0;
    int activeTechCount = 0;

    StringBuilder catLabels = new StringBuilder();
    StringBuilder catData = new StringBuilder();
    StringBuilder deptLabels = new StringBuilder();
    StringBuilder deptData = new StringBuilder();
    StringBuilder monthLabels = new StringBuilder();
    StringBuilder monthTotalData = new StringBuilder();
    StringBuilder monthResolvedData = new StringBuilder();

    Set<String> deptFilterOptions = new TreeSet<>();
    Set<String> techFilterOptions = new TreeSet<>();
    List<Map<String, String>> allIssues = new ArrayList<>();

    try (Connection conn = DBConnection.getConnection()) {
        Statement st = conn.createStatement();

        ResultSet rs = st.executeQuery("SELECT status, COUNT(*) as count FROM issues GROUP BY status");
        while (rs.next()) {
            int count = rs.getInt("count");
            totalIssues += count;
            String status = rs.getString("status");
            if ("Pending".equals(status)) pendingIssues += count;
            else if ("Assigned".equals(status)) assignedIssues += count;
            else if ("In Progress".equals(status)) progressIssues += count;
            else if ("Resolved".equals(status)) resolvedIssues += count;
            else if ("Rejected".equals(status)) rejectedIssues += count;
        }

        ResultSet rsRat = st.executeQuery("SELECT AVG(user_rating) as avg_r, COUNT(user_rating) as cnt_r FROM issues WHERE user_rating IS NOT NULL AND user_rating > 0");
        if (rsRat.next()) {
            avgRating = rsRat.getDouble("avg_r");
            ratedCount = rsRat.getInt("cnt_r");
        }

        ResultSet rsTechCnt = st.executeQuery("SELECT COUNT(*) FROM technicians WHERE active = 1");
        if (rsTechCnt.next()) activeTechCount = rsTechCnt.getInt(1);

        ResultSet rsCat = st.executeQuery("SELECT category, COUNT(*) as count FROM issues GROUP BY category ORDER BY count DESC");
        while (rsCat.next()) {
            catLabels.append(jsStr(rsCat.getString("category"))).append(",");
            catData.append(rsCat.getInt("count")).append(",");
        }

        ResultSet rsDept = st.executeQuery(
            "SELECT COALESCE(NULLIF(TRIM(u.department), ''), 'Unspecified') as dept, COUNT(*) as count " +
            "FROM issues i JOIN users u ON i.user_id = u.id GROUP BY dept ORDER BY count DESC LIMIT 8");
        while (rsDept.next()) {
            deptLabels.append(jsStr(rsDept.getString("dept"))).append(",");
            deptData.append(rsDept.getInt("count")).append(",");
        }

        ResultSet rsMon = st.executeQuery(
            "SELECT DATE_FORMAT(created_at, '%Y-%m') as ym, " +
            "DATE_FORMAT(created_at, '%b %Y') as label, " +
            "COUNT(*) as total_cnt, " +
            "SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END) as res_cnt " +
            "FROM issues GROUP BY ym, label ORDER BY ym ASC LIMIT 12");
        while (rsMon.next()) {
            monthLabels.append(jsStr(rsMon.getString("label"))).append(",");
            monthTotalData.append(rsMon.getInt("total_cnt")).append(",");
            monthResolvedData.append(rsMon.getInt("res_cnt")).append(",");
        }

        String sql = "SELECT i.*, u.full_name, u.email, u.phone, u.department, " +
            "t.name as tech_name, t.phone_number as tech_phone " +
            "FROM issues i " +
            "JOIN users u ON i.user_id = u.id " +
            "LEFT JOIN technicians t ON i.assigned_technician_id = t.id " +
            "ORDER BY FIELD(i.status,'Pending','Assigned','In Progress','Resolved','Rejected'), i.created_at DESC";
        ResultSet rsList = st.executeQuery(sql);
        while (rsList.next()) {
            Map<String, String> m = new HashMap<>();
            int iid = rsList.getInt("id");
            String dept = rsList.getString("department") != null ? rsList.getString("department") : "Unspecified";
            String techName = rsList.getString("tech_name") != null ? rsList.getString("tech_name") : "";
            if (!dept.isEmpty()) deptFilterOptions.add(dept);
            if (!techName.isEmpty()) techFilterOptions.add(techName);

            m.put("id", String.valueOf(iid));
            m.put("ref", String.format("#%04d", iid));
            m.put("reporter", rsList.getString("full_name"));
            m.put("email", rsList.getString("email") != null ? rsList.getString("email") : "");
            m.put("phone", rsList.getString("phone") != null ? rsList.getString("phone") : "");
            m.put("department", dept);
            m.put("title", rsList.getString("title"));
            m.put("location", rsList.getString("location"));
            m.put("description", rsList.getString("description") != null ? rsList.getString("description") : "");
            m.put("category", rsList.getString("category"));
            m.put("status", rsList.getString("status"));
            m.put("remark", rsList.getString("admin_remark") != null ? rsList.getString("admin_remark") : "");
            m.put("techId", String.valueOf(rsList.getInt("assigned_technician_id")));
            m.put("techName", techName);
            m.put("techPhone", rsList.getString("tech_phone") != null ? rsList.getString("tech_phone") : "");
            m.put("image", rsList.getString("image_path") != null ? rsList.getString("image_path") : "");
            m.put("rating", String.valueOf(rsList.getInt("user_rating")));
            m.put("feedback", rsList.getString("user_feedback") != null ? rsList.getString("user_feedback") : "");
            m.put("created", ccDateStr(rsList.getTimestamp("created_at")));
            m.put("updated", ccDateTimeStr(rsList.getTimestamp("updated_at")));
            allIssues.add(m);
        }
    } catch (Exception e) { e.printStackTrace(); }

    int resolutionRate = totalIssues > 0 ? Math.round((resolvedIssues * 100.0f) / totalIssues) : 0;
    String avgRatingFormatted = ratedCount > 0 ? String.format(java.util.Locale.US, "%.1f", avgRating) : "—";

    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Command Center — CampusCare Admin</title>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/admin-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Command Center"/>
            <jsp:param name="sectionLabel" value="Admin Operations"/>
        </jsp:include>

        <main class="cc-page-container">
            <div class="cc-page-head">
                <div>
                    <h1>Campus Maintenance Command Center</h1>
                    <p>Monitor live facility complaints, dispatch specialist staff, and review campus analytics.</p>
                </div>
                <div class="cc-page-actions cc-no-print">
                    <a href="<%= ctx %>/admin-technicians.jsp" class="cc-btn cc-btn-outline">
                        <i class="fas fa-hard-hat"></i> Maintenance Staff (<%= activeTechCount %>)
                    </a>
                    <button type="button" class="cc-btn cc-btn-primary" onclick="window.print()">
                        <i class="fas fa-print"></i> Print Summary
                    </button>
                </div>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <!-- Bento Grid -->
            <div class="cc-bento">
                <!-- Executive KPI Row (12 cols) -->
                <div class="cc-span-12 cc-kpi-row cc-kpi-row-6">
                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Total Complaints</span>
                            <span class="cc-kpi-icon navy"><i class="fas fa-layer-group"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= totalIssues %></div>
                        <div class="cc-kpi-foot">Resolution rate: <strong><%= resolutionRate %>%</strong></div>
                    </div>

                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Pending</span>
                            <span class="cc-kpi-icon amber"><i class="fas fa-hourglass-half"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= pendingIssues %></div>
                        <div class="cc-kpi-foot">Needs triage &amp; dispatch</div>
                    </div>

                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Assigned</span>
                            <span class="cc-kpi-icon blue"><i class="fas fa-user-check"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= assignedIssues %></div>
                        <div class="cc-kpi-foot">Queued for technician</div>
                    </div>

                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">In Progress</span>
                            <span class="cc-kpi-icon progress"><i class="fas fa-wrench"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= progressIssues %></div>
                        <div class="cc-kpi-foot">Active field repairs</div>
                    </div>

                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Resolved</span>
                            <span class="cc-kpi-icon green"><i class="fas fa-check-double"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= resolvedIssues %></div>
                        <div class="cc-kpi-foot">Avg rating: <strong><%= avgRatingFormatted %> ★</strong> (<%= ratedCount %>)</div>
                    </div>

                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Rejected</span>
                            <span class="cc-kpi-icon red"><i class="fas fa-ban"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= rejectedIssues %></div>
                        <div class="cc-kpi-foot">Closed / duplicate</div>
                    </div>
                </div>

                <!-- Monthly Complaint Trend Line Chart (8 cols) -->
                <section class="cc-card cc-span-8">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-chart-line"></i> Monthly Complaint Trends</div>
                            <div class="cc-card-subtitle">Reported vs. resolved complaint volume by month</div>
                        </div>
                    </div>
                    <div class="cc-card-body">
                        <div class="cc-chart-box">
                            <canvas id="monthlyTrendChart"></canvas>
                        </div>
                    </div>
                </section>

                <!-- Status Distribution Donut (4 cols) -->
                <section class="cc-card cc-span-4">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-chart-pie"></i> Status Distribution</div>
                            <div class="cc-card-subtitle">Current queue breakdown</div>
                        </div>
                    </div>
                    <div class="cc-card-body">
                        <div class="cc-chart-box">
                            <canvas id="statusChart"></canvas>
                        </div>
                    </div>
                </section>

                <!-- Category Bar Chart (6 cols) -->
                <section class="cc-card cc-span-6">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-chart-bar"></i> Issues by Category</div>
                            <div class="cc-card-subtitle">Demand across campus maintenance trades</div>
                        </div>
                    </div>
                    <div class="cc-card-body">
                        <div class="cc-chart-box">
                            <canvas id="categoryChart"></canvas>
                        </div>
                    </div>
                </section>

                <!-- Department Breakdown Horizontal Bar Chart (6 cols) -->
                <section class="cc-card cc-span-6">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-building-columns"></i> Department-wise Statistics</div>
                            <div class="cc-card-subtitle">Volume of complaints raised per department</div>
                        </div>
                    </div>
                    <div class="cc-card-body">
                        <div class="cc-chart-box">
                            <canvas id="departmentChart"></canvas>
                        </div>
                    </div>
                </section>

                <!-- All Campus Complaints Management Card (12 cols) -->
                <section class="cc-card cc-span-12">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-list-check"></i> Campus Complaint Queue</div>
                            <div class="cc-card-subtitle">Search, filter, inspect full descriptions, assign technicians, and update status</div>
                        </div>
                        <span class="cc-tag cc-tag-navy cc-tabular"><%= allIssues.size() %> Total Records</span>
                    </div>

                    <% if (!allIssues.isEmpty()) { %>
                    <div class="cc-toolbar">
                        <div class="cc-input-wrap cc-input-icon-left cc-search-box">
                            <i class="fas fa-search cc-input-prefix-icon"></i>
                            <input type="search" id="adminSearch" class="cc-input" placeholder="Search ID, title, reporter, location...">
                        </div>
                        <select id="adminStatusFilter" class="cc-select cc-filter-select" aria-label="Filter by status">
                            <option value="all">All Statuses</option>
                            <option value="Pending">Pending</option>
                            <option value="Assigned">Assigned</option>
                            <option value="In Progress">In Progress</option>
                            <option value="Resolved">Resolved</option>
                            <option value="Rejected">Rejected</option>
                        </select>
                        <select id="adminCatFilter" class="cc-select cc-filter-select" aria-label="Filter by category">
                            <option value="all">All Categories</option>
                            <option value="IT & Network">IT &amp; Network</option>
                            <option value="Electrical">Electrical</option>
                            <option value="Plumbing">Plumbing</option>
                            <option value="Infrastructure">Infrastructure</option>
                            <option value="Cleanliness">Cleanliness</option>
                            <option value="Other">Other</option>
                        </select>
                        <select id="adminDeptFilter" class="cc-select cc-filter-select" aria-label="Filter by department">
                            <option value="all">All Departments</option>
                            <% for (String dOpt : deptFilterOptions) { %>
                                <option value="<%= ccEsc(dOpt) %>"><%= ccEsc(dOpt) %></option>
                            <% } %>
                        </select>
                        <select id="adminTechFilter" class="cc-select cc-filter-select" aria-label="Filter by technician">
                            <option value="all">All Staff</option>
                            <option value="Unassigned">Unassigned</option>
                            <% for (String tOpt : techFilterOptions) { %>
                                <option value="<%= ccEsc(tOpt) %>"><%= ccEsc(tOpt) %></option>
                            <% } %>
                        </select>
                        <button type="button" id="adminFilterReset" class="cc-btn cc-btn-ghost cc-btn-sm">
                            <i class="fas fa-rotate-left"></i> Reset
                        </button>
                    </div>
                    <% } %>

                    <% if (allIssues.isEmpty()) { %>
                        <div class="cc-empty">
                            <div class="cc-empty-icon"><i class="fas fa-check-circle"></i></div>
                            <h3>No complaints in the system</h3>
                            <p>All clear — no campus facility complaints have been submitted yet.</p>
                        </div>
                    <% } else { %>
                        <div class="cc-table-wrap cc-desktop-table-only">
                            <table class="cc-table">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Reporter</th>
                                        <th>Complaint &amp; Location</th>
                                        <th>Category</th>
                                        <th>Assigned Staff</th>
                                        <th>Status</th>
                                        <th>Submitted</th>
                                        <th style="text-align:right;" class="cc-no-print">Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% for (Map<String, String> item : allIssues) {
                                        String st = item.get("status");
                                        String tName = item.get("techName");
                                        String techFilterVal = tName.isEmpty() ? "Unassigned" : tName;
                                        String searchBlob = item.get("ref") + " " + item.get("title") + " " + item.get("location") + " " +
                                                            item.get("reporter") + " " + item.get("department") + " " + item.get("category") + " " + tName;
                                    %>
                                    <tr class="admin-issue-row"
                                        data-search="<%= ccEsc(searchBlob) %>"
                                        data-status="<%= ccEsc(st) %>"
                                        data-category="<%= ccEsc(item.get("category")) %>"
                                        data-department="<%= ccEsc(item.get("department")) %>"
                                        data-technician="<%= ccEsc(techFilterVal) %>">
                                        <td><span class="cc-mono" style="font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %></span></td>
                                        <td>
                                            <span style="font-weight:600;display:block;"><%= ccEsc(item.get("reporter")) %></span>
                                            <span style="font-size:0.75rem;color:var(--cc-text-secondary);"><%= ccEsc(item.get("department")) %></span>
                                        </td>
                                        <td>
                                            <span class="cc-issue-title"><%= ccEsc(item.get("title")) %></span>
                                            <span class="cc-issue-meta"><i class="fas fa-map-marker-alt"></i> <%= ccEsc(item.get("location")) %></span>
                                        </td>
                                        <td><span class="cc-tag"><%= ccEsc(item.get("category")) %></span></td>
                                        <td>
                                            <% if (!tName.isEmpty()) { %>
                                                <div style="font-weight:600;font-size:0.8125rem;"><%= ccEsc(tName) %></div>
                                                <% if (!item.get("techPhone").isEmpty()) { %>
                                                    <a href="tel:<%= ccEsc(item.get("techPhone")) %>" style="font-size:0.75rem;">
                                                        <i class="fas fa-phone"></i> <%= ccEsc(item.get("techPhone")) %>
                                                    </a>
                                                <% } %>
                                            <% } else { %>
                                                <span style="color:var(--cc-text-muted);font-size:0.8rem;">Unassigned</span>
                                            <% } %>
                                        </td>
                                        <td><span class="cc-badge <%= ccStatusClass(st) %>"><span class="cc-badge-dot"></span><%= ccEsc(st) %></span></td>
                                        <td class="cc-tabular" style="font-size:0.8125rem;color:var(--cc-text-secondary);"><%= ccEsc(item.get("created")) %></td>
                                        <td style="text-align:right;" class="cc-no-print">
                                            <div style="display:inline-flex;gap:0.375rem;align-items:center;">
                                                <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                                    onclick="openAdminDetailModal(this)"
                                                    title="Inspect full ticket details"
                                                    data-id="<%= ccEsc(item.get("id")) %>"
                                                    data-ref="<%= ccEsc(item.get("ref")) %>"
                                                    data-title="<%= ccEsc(item.get("title")) %>"
                                                    data-category="<%= ccEsc(item.get("category")) %>"
                                                    data-location="<%= ccEsc(item.get("location")) %>"
                                                    data-description="<%= ccEsc(item.get("description")) %>"
                                                    data-status="<%= ccEsc(st) %>"
                                                    data-remark="<%= ccEsc(item.get("remark")) %>"
                                                    data-reporter="<%= ccEsc(item.get("reporter")) %>"
                                                    data-email="<%= ccEsc(item.get("email")) %>"
                                                    data-phone="<%= ccEsc(item.get("phone")) %>"
                                                    data-department="<%= ccEsc(item.get("department")) %>"
                                                    data-tech-name="<%= ccEsc(tName) %>"
                                                    data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                                    data-image="<%= ccEsc(item.get("image")) %>"
                                                    data-rating="<%= ccEsc(item.get("rating")) %>"
                                                    data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                                    data-created="<%= ccEsc(item.get("created")) %>"
                                                    data-updated="<%= ccEsc(item.get("updated")) %>">
                                                    <i class="fas fa-eye"></i>
                                                </button>

                                                <% if (!item.get("image").isEmpty()) { %>
                                                <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                                    onclick="openImageModal('<%= ctx %>/uploads/<%= ccEsc(item.get("image")) %>')" title="View attached photo">
                                                    <i class="fas fa-image"></i>
                                                </button>
                                                <% } %>

                                                <% if ("Resolved".equals(st)) { %>
                                                    <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm"
                                                        onclick="viewFeedback(this)"
                                                        data-rating="<%= ccEsc(item.get("rating")) %>"
                                                        data-feedback="<%= ccEsc(item.get("feedback")) %>">
                                                        <i class="fas fa-star"></i> Feedback
                                                    </button>
                                                <% } else { %>
                                                    <button type="button" class="cc-btn cc-btn-primary cc-btn-sm"
                                                        onclick="openUpdateModal(this)"
                                                        data-id="<%= ccEsc(item.get("id")) %>"
                                                        data-ref="<%= ccEsc(item.get("ref")) %>"
                                                        data-title="<%= ccEsc(item.get("title")) %>"
                                                        data-description="<%= ccEsc(item.get("description")) %>"
                                                        data-location="<%= ccEsc(item.get("location")) %>"
                                                        data-status="<%= ccEsc(st) %>"
                                                        data-remark="<%= ccEsc(item.get("remark")) %>"
                                                        data-category="<%= ccEsc(item.get("category")) %>"
                                                        data-tech-id="<%= ccEsc(item.get("techId")) %>">
                                                        <i class="fas fa-sliders"></i> Manage
                                                    </button>
                                                <% } %>
                                            </div>
                                        </td>
                                    </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>

                        <!-- Mobile Cards -->
                        <div class="cc-mobile-cards">
                            <% for (Map<String, String> item : allIssues) {
                                String st = item.get("status");
                                String tName = item.get("techName");
                            %>
                            <div class="cc-mobile-item admin-issue-card">
                                <div class="cc-mobile-item-head">
                                    <div>
                                        <span class="cc-mono" style="font-size:0.75rem;font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %> &bull; <%= ccEsc(item.get("reporter")) %></span>
                                        <strong style="display:block;font-size:0.925rem;"><%= ccEsc(item.get("title")) %></strong>
                                    </div>
                                    <span class="cc-badge <%= ccStatusClass(st) %>"><span class="cc-badge-dot"></span><%= ccEsc(st) %></span>
                                </div>
                                <div class="cc-mobile-item-grid">
                                    <div><strong style="color:var(--cc-text);">Category:</strong> <%= ccEsc(item.get("category")) %></div>
                                    <div><strong style="color:var(--cc-text);">Dept:</strong> <%= ccEsc(item.get("department")) %></div>
                                    <div><strong style="color:var(--cc-text);">Location:</strong> <%= ccEsc(item.get("location")) %></div>
                                    <div><strong style="color:var(--cc-text);">Staff:</strong> <%= !tName.isEmpty() ? ccEsc(tName) : "Unassigned" %></div>
                                </div>
                                <div class="cc-mobile-item-actions">
                                    <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                        onclick="openAdminDetailModal(this)"
                                        data-id="<%= ccEsc(item.get("id")) %>"
                                        data-ref="<%= ccEsc(item.get("ref")) %>"
                                        data-title="<%= ccEsc(item.get("title")) %>"
                                        data-category="<%= ccEsc(item.get("category")) %>"
                                        data-location="<%= ccEsc(item.get("location")) %>"
                                        data-description="<%= ccEsc(item.get("description")) %>"
                                        data-status="<%= ccEsc(st) %>"
                                        data-remark="<%= ccEsc(item.get("remark")) %>"
                                        data-reporter="<%= ccEsc(item.get("reporter")) %>"
                                        data-email="<%= ccEsc(item.get("email")) %>"
                                        data-phone="<%= ccEsc(item.get("phone")) %>"
                                        data-department="<%= ccEsc(item.get("department")) %>"
                                        data-tech-name="<%= ccEsc(tName) %>"
                                        data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                        data-image="<%= ccEsc(item.get("image")) %>"
                                        data-rating="<%= ccEsc(item.get("rating")) %>"
                                        data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                        data-created="<%= ccEsc(item.get("created")) %>"
                                        data-updated="<%= ccEsc(item.get("updated")) %>">
                                        <i class="fas fa-eye"></i> Inspect
                                    </button>
                                    <% if ("Resolved".equals(st)) { %>
                                        <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm"
                                            onclick="viewFeedback(this)"
                                            data-rating="<%= ccEsc(item.get("rating")) %>"
                                            data-feedback="<%= ccEsc(item.get("feedback")) %>">
                                            <i class="fas fa-star"></i> Feedback
                                        </button>
                                    <% } else { %>
                                        <button type="button" class="cc-btn cc-btn-primary cc-btn-sm" style="flex:1;"
                                            onclick="openUpdateModal(this)"
                                            data-id="<%= ccEsc(item.get("id")) %>"
                                            data-ref="<%= ccEsc(item.get("ref")) %>"
                                            data-title="<%= ccEsc(item.get("title")) %>"
                                            data-description="<%= ccEsc(item.get("description")) %>"
                                            data-location="<%= ccEsc(item.get("location")) %>"
                                            data-status="<%= ccEsc(st) %>"
                                            data-remark="<%= ccEsc(item.get("remark")) %>"
                                            data-category="<%= ccEsc(item.get("category")) %>"
                                            data-tech-id="<%= ccEsc(item.get("techId")) %>">
                                            <i class="fas fa-sliders"></i> Manage
                                        </button>
                                    <% } %>
                                </div>
                            </div>
                            <% } %>
                        </div>

                        <div id="adminEmptyFilter" class="cc-empty" style="display:none;">
                            <div class="cc-empty-icon"><i class="fas fa-filter-circle-xmark"></i></div>
                            <h3>No complaints match those filters</h3>
                            <p>Try resetting one of the active status, department, or search filters.</p>
                        </div>

                        <div class="cc-pagination">
                            <span id="adminPageInfo" class="cc-tabular"></span>
                            <div id="adminPageBtns" class="cc-page-btns"></div>
                        </div>
                    <% } %>
                </section>
            </div>
        </main>
    </div>
</div>

<!-- Admin Inspect Detail Modal -->
<div class="cc-modal-backdrop" id="adminDetailModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="adminDetailHeading">
        <div class="cc-modal-header">
            <h3 id="adminDetailHeading"><i class="fas fa-clipboard-check"></i> <span>Complaint Details</span></h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('adminDetailModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body" id="adminDetailBody"></div>
    </div>
</div>

<!-- Update & Assign Technician Modal -->
<div class="cc-modal-backdrop" id="updateModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="updateModalHeading">
        <div class="cc-modal-header">
            <h3 id="updateModalHeading"><i class="fas fa-sliders"></i> <span>Manage &amp; Dispatch Complaint</span></h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('updateModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div id="updateIssueContext" class="cc-detail-box" style="margin-bottom:1.125rem;"></div>

            <form id="updateIssueForm" action="<%= ctx %>/UpdateStatusServlet" method="post">
                <jsp:include page="includes/csrf-field.jsp"/>
                <input type="hidden" name="issueId" id="modalIssueId">
                <input type="hidden" name="assignedTechnicianId" id="modalTechId">
                <input type="hidden" name="banUser" id="banUserInput" value="false">

                <div id="techSuggestArea" style="display:none;" class="cc-tech-panel">
                    <div class="cc-tech-panel-label">
                        <i class="fas fa-hard-hat" style="color:var(--cc-blue);"></i>
                        Suggested Active Technicians for <span id="techSuggestCatLabel"></span>
                    </div>
                    <div class="cc-tech-chips" id="techChips"></div>
                </div>

                <div class="cc-field">
                    <label for="modalStatus" class="cc-label">Workflow Status <span class="cc-req">*</span></label>
                    <select name="status" id="modalStatus" class="cc-select" required>
                        <option value="Pending">Pending</option>
                        <option value="Assigned">Assigned</option>
                        <option value="In Progress">In Progress</option>
                        <option value="Resolved">Resolved</option>
                        <option value="Rejected">Rejected</option>
                    </select>
                </div>

                <div class="cc-field">
                    <label for="modalRemark" class="cc-label">Official Resolution Notes <span class="cc-opt">(visible to reporter)</span></label>
                    <textarea name="adminRemark" id="modalRemark" class="cc-textarea" rows="4" placeholder="Add inspection findings, assigned repair steps, or rejection reason..."></textarea>
                </div>

                <div class="cc-form-actions">
                    <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('updateModal')">Cancel</button>
                    <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-save"></i> Save Changes</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Photo Evidence Modal -->
<div class="cc-modal-backdrop" id="imageModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="adminPhotoHeading">
        <div class="cc-modal-header">
            <h3 id="adminPhotoHeading"><i class="fas fa-image"></i> Photo Evidence</h3>
            <button type="button" class="cc-modal-close" onclick="closeImageModal()" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div style="text-align:center;background:var(--cc-surface-subtle);border:1px solid var(--cc-border);border-radius:var(--cc-radius-md);padding:1rem;">
                <img id="previewImage" src="" alt="Issue photo" style="max-height:420px;margin:0 auto;border-radius:var(--cc-radius-sm);" onerror="this.style.display='none'; document.getElementById('imageError').style.display='block';">
                <p id="imageError" style="display:none;color:var(--cc-danger-text);padding:2rem;">
                    <i class="fas fa-exclamation-triangle"></i> Unable to load image.
                </p>
            </div>
        </div>
    </div>
</div>

<!-- User Feedback Modal -->
<div class="cc-modal-backdrop" id="customFeedbackModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="feedbackModalHeading">
        <div class="cc-modal-header">
            <h3 id="feedbackModalHeading"><i class="fas fa-star" style="color:var(--cc-warning);"></i> Reporter Satisfaction</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('customFeedbackModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div class="cc-detail-box" style="margin-bottom:1rem;">
                <span>Star Rating</span>
                <strong id="feedbackModalRating" style="font-size:1.15rem;color:var(--cc-navy);"></strong>
            </div>
            <div class="cc-detail-box">
                <span>Written Feedback</span>
                <strong id="feedbackModalText" style="font-weight:500;line-height:1.5;"></strong>
            </div>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('customFeedbackModal')">Close</button>
            </div>
        </div>
    </div>
</div>

<!-- Reject & Ban Confirmation Modal -->
<div class="cc-modal-backdrop" id="customBanModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="rejectBanHeading">
        <div class="cc-modal-header">
            <h3 id="rejectBanHeading"><i class="fas fa-triangle-exclamation" style="color:var(--cc-danger);"></i> Confirm Request Rejection</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('customBanModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p style="font-size:0.9rem;color:var(--cc-text-secondary);">
                You are setting this complaint status to <strong style="color:var(--cc-danger-text);">Rejected</strong>. Would you also like to restrict this user account from submitting future complaints?
            </p>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="confirmBan(false)">Reject Only</button>
                <button type="button" class="cc-btn cc-btn-danger-solid" onclick="confirmBan(true)">Reject &amp; Ban User</button>
            </div>
        </div>
    </div>
</div>

<script>
var CTX = '<%= ctx %>';
window.banModalConfirmed = false;

document.addEventListener('DOMContentLoaded', function() {
    if (document.querySelector('.admin-issue-row')) {
        CampusCare.initDataView({
            rowSelector: '.admin-issue-row',
            cardSelector: '.admin-issue-card',
            searchId: 'adminSearch',
            filters: [
                { id: 'adminStatusFilter', attr: 'status' },
                { id: 'adminCatFilter', attr: 'category' },
                { id: 'adminDeptFilter', attr: 'department' },
                { id: 'adminTechFilter', attr: 'technician' }
            ],
            resetId: 'adminFilterReset',
            emptyId: 'adminEmptyFilter',
            infoId: 'adminPageInfo',
            pageBtnsId: 'adminPageBtns',
            pageSize: 10
        });
    }

    initAdminCharts();
});

function initAdminCharts() {
    if (typeof Chart === 'undefined') return;
    Chart.defaults.font.family = "'Inter', sans-serif";
    Chart.defaults.color = '#66758A';

    var ctxMonth = document.getElementById('monthlyTrendChart');
    if (ctxMonth) {
        new Chart(ctxMonth, {
            type: 'line',
            data: {
                labels: [<%= monthLabels.toString() %>],
                datasets: [
                    {
                        label: 'Submitted',
                        data: [<%= monthTotalData.toString() %>],
                        borderColor: '#173B63',
                        backgroundColor: 'rgba(23, 59, 99, 0.08)',
                        fill: true,
                        tension: 0.3,
                        pointRadius: 4,
                        pointBackgroundColor: '#173B63'
                    },
                    {
                        label: 'Resolved',
                        data: [<%= monthResolvedData.toString() %>],
                        borderColor: '#16A36A',
                        backgroundColor: 'rgba(22, 163, 106, 0.08)',
                        fill: true,
                        tension: 0.3,
                        pointRadius: 4,
                        pointBackgroundColor: '#16A36A'
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: { legend: { position: 'top', align: 'end' } },
                scales: {
                    y: { beginAtZero: true, ticks: { stepSize: 1 }, grid: { color: '#E3EAF2' } },
                    x: { grid: { display: false } }
                }
            }
        });
    }

    var ctxStatus = document.getElementById('statusChart');
    if (ctxStatus) {
        new Chart(ctxStatus, {
            type: 'doughnut',
            data: {
                labels: ['Pending', 'Assigned', 'In Progress', 'Resolved', 'Rejected'],
                datasets: [{
                    data: [<%= pendingIssues %>, <%= assignedIssues %>, <%= progressIssues %>, <%= resolvedIssues %>, <%= rejectedIssues %>],
                    backgroundColor: ['#E9A23B', '#2878B5', '#6D5BD0', '#16A36A', '#DC4545'],
                    borderColor: '#FFFFFF',
                    borderWidth: 2
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '64%',
                plugins: { legend: { position: 'bottom', labels: { boxWidth: 12, padding: 12 } } }
            }
        });
    }

    var ctxCategory = document.getElementById('categoryChart');
    if (ctxCategory) {
        new Chart(ctxCategory, {
            type: 'bar',
            data: {
                labels: [<%= catLabels.toString() %>],
                datasets: [{
                    label: 'Complaints',
                    data: [<%= catData.toString() %>],
                    backgroundColor: '#2878B5',
                    borderRadius: 6,
                    maxBarThickness: 42
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: { legend: { display: false } },
                scales: {
                    y: { beginAtZero: true, ticks: { stepSize: 1 }, grid: { color: '#E3EAF2' } },
                    x: { grid: { display: false } }
                }
            }
        });
    }

    var ctxDept = document.getElementById('departmentChart');
    if (ctxDept) {
        new Chart(ctxDept, {
            type: 'bar',
            data: {
                labels: [<%= deptLabels.toString() %>],
                datasets: [{
                    label: 'Complaints',
                    data: [<%= deptData.toString() %>],
                    backgroundColor: '#173B63',
                    borderRadius: 6,
                    maxBarThickness: 26
                }]
            },
            options: {
                indexAxis: 'y',
                responsive: true,
                maintainAspectRatio: false,
                plugins: { legend: { display: false } },
                scales: {
                    x: { beginAtZero: true, ticks: { stepSize: 1 }, grid: { color: '#E3EAF2' } },
                    y: { grid: { display: false } }
                }
            }
        });
    }
}

function viewFeedback(btn) {
    var d = btn.dataset;
    var r = Number(d.rating || 0);
    if (r === 0) {
        document.getElementById('feedbackModalRating').textContent = 'Not yet rated';
        document.getElementById('feedbackModalText').textContent = 'The reporter has not submitted satisfaction feedback yet.';
    } else {
        document.getElementById('feedbackModalRating').textContent = r + ' / 5 Stars';
        document.getElementById('feedbackModalText').textContent = d.feedback || 'No written comments provided.';
    }
    CampusCare.openModal('customFeedbackModal');
}

function openImageModal(url) {
    var img = document.getElementById('previewImage');
    var err = document.getElementById('imageError');
    img.style.display = 'block';
    err.style.display = 'none';
    img.src = url;
    CampusCare.openModal('imageModal');
}
function closeImageModal() {
    CampusCare.closeModal('imageModal');
    document.getElementById('previewImage').src = '';
}

function openAdminDetailModal(btn) {
    var d = btn.dataset;
    var esc = CampusCare.escapeHtml;
    var heading = document.querySelector('#adminDetailHeading span');
    if (heading) heading.textContent = d.ref + ' — ' + d.title;

    var imgHtml = d.image
        ? '<div style="margin-top:1rem;"><span class="cc-label">Photo Evidence</span>' +
          '<img src="' + CTX + '/uploads/' + encodeURIComponent(d.image) + '" alt="Evidence photo" style="max-height:260px;border-radius:10px;border:1px solid var(--cc-border);"></div>'
        : '';

    var remarkHtml = d.remark
        ? '<div class="cc-remark-box" style="margin-top:1rem;"><strong style="display:block;font-size:0.725rem;text-transform:uppercase;margin-bottom:0.25rem;">Admin Resolution Notes</strong>' + esc(d.remark) + '</div>'
        : '';

    var techInfo = d.techName
        ? esc(d.techName) + (d.techPhone ? ' (' + esc(d.techPhone) + ')' : '')
        : 'Unassigned';

    document.getElementById('adminDetailBody').innerHTML =
        '<div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:0.5rem;margin-bottom:1rem;">' +
            CampusCare.statusBadgeHtml(d.status) +
            '<span class="cc-tag">' + esc(d.category) + '</span>' +
        '</div>' +
        '<div class="cc-detail-grid" style="margin-bottom:1rem;">' +
            '<div class="cc-detail-box"><span>Reporter</span><strong>' + esc(d.reporter) + ' (' + esc(d.department) + ')</strong></div>' +
            '<div class="cc-detail-box"><span>Reporter Contact</span><strong>' + esc(d.email) + (d.phone ? ' • ' + esc(d.phone) : '') + '</strong></div>' +
            '<div class="cc-detail-box"><span>Location</span><strong>' + esc(d.location) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Assigned Staff</span><strong>' + techInfo + '</strong></div>' +
            '<div class="cc-detail-box"><span>Submitted</span><strong>' + esc(d.created) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Last Updated</span><strong>' + esc(d.updated) + '</strong></div>' +
        '</div>' +
        '<div class="cc-detail-box" style="margin-bottom:1rem;"><span>Full Description</span><strong>' +
            (d.description ? esc(d.description) : '<em style="color:var(--cc-text-muted);font-weight:400;">No additional description provided.</em>') +
        '</strong></div>' +
        '<span class="cc-label">Lifecycle Timeline</span>' +
        CampusCare.buildTimelineHtml(d) +
        remarkHtml + imgHtml +
        '<div class="cc-form-actions">' +
            '<button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal(\'adminDetailModal\')">Close</button>' +
        '</div>';

    CampusCare.openModal('adminDetailModal');
}

function openUpdateModal(btn) {
    var d = btn.dataset;
    var esc = CampusCare.escapeHtml;
    window.banModalConfirmed = false;
    document.getElementById('banUserInput').value = 'false';

    var heading = document.querySelector('#updateModalHeading span');
    if (heading) heading.textContent = 'Manage ' + d.ref;

    document.getElementById('modalIssueId').value = d.id;
    var statusSelect = document.getElementById('modalStatus');
    statusSelect.value = d.status || 'Pending';
    document.getElementById('modalRemark').value = d.remark || '';

    var techIdNum = Number(d.techId || 0);
    document.getElementById('modalTechId').value = techIdNum > 0 ? String(techIdNum) : '';

    document.getElementById('updateIssueContext').innerHTML =
        '<span>' + esc(d.ref) + ' &bull; ' + esc(d.location) + '</span>' +
        '<strong style="display:block;margin-bottom:0.25rem;">' + esc(d.title) + '</strong>' +
        (d.description ? '<div style="font-size:0.8125rem;color:var(--cc-text-secondary);">' + esc(d.description) + '</div>' : '');

    document.getElementById('techSuggestCatLabel').textContent = d.category;
    CampusCare.openModal('updateModal');
    loadTechnicians(d.category, techIdNum);
}

function loadTechnicians(category, currentTechId) {
    var area = document.getElementById('techSuggestArea');
    var chips = document.getElementById('techChips');
    if (!category) { area.style.display = 'none'; return; }

    fetch(CTX + '/TechnicianServlet?category=' + encodeURIComponent(category))
        .then(function(r) { return r.json(); })
        .then(function(data) {
            chips.innerHTML = '';
            if (!data || data.length === 0) {
                area.style.display = 'none';
                return;
            }
            area.style.display = 'block';
            data.forEach(function(t) {
                var chip = document.createElement('div');
                chip.className = 'cc-tech-chip' + (t.id == currentTechId ? ' selected' : '');
                chip.innerHTML =
                    '<div class="cc-tech-chip-main"><i class="fas fa-hard-hat"></i><span>' + CampusCare.escapeHtml(t.name) + '</span></div>' +
                    '<a class="cc-tech-chip-call" href="tel:' + CampusCare.escapeHtml(t.phone) + '" onclick="event.stopPropagation();">' +
                    '<i class="fas fa-phone"></i> ' + CampusCare.escapeHtml(t.phone) + '</a>';

                chip.addEventListener('click', function() {
                    if (chip.classList.contains('selected')) {
                        chip.classList.remove('selected');
                        document.getElementById('modalTechId').value = '';
                    } else {
                        document.querySelectorAll('.cc-tech-chip').forEach(function(c) { c.classList.remove('selected'); });
                        chip.classList.add('selected');
                        document.getElementById('modalTechId').value = t.id;
                    }
                });
                chips.appendChild(chip);
            });
        })
        .catch(function() { area.style.display = 'none'; });
}

document.getElementById('updateIssueForm').addEventListener('submit', function(e) {
    var status = document.getElementById('modalStatus').value;
    if (status === 'Rejected' && !window.banModalConfirmed) {
        e.preventDefault();
        CampusCare.openModal('customBanModal');
    }
});

function confirmBan(banUserChoice) {
    CampusCare.closeModal('customBanModal');
    document.getElementById('banUserInput').value = banUserChoice ? 'true' : 'false';
    window.banModalConfirmed = true;
    document.getElementById('updateIssueForm').submit();
}
</script>
</body>
</html>
