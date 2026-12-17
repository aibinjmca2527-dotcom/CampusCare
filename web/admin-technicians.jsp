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
    String ctx = request.getContextPath();
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    int totalTech = 0, activeTech = 0, inactiveTech = 0;
    int totalOpenTasks = 0, totalCompletedTasks = 0;

    List<Map<String, String>> techs = new ArrayList<>();
    Map<Integer, List<Map<String, String>>> tasksByTech = new HashMap<>();

    try (Connection conn = DBConnection.getConnection()) {
        Statement st = conn.createStatement();
        ResultSet rs = st.executeQuery(
            "SELECT t.*, " +
            "SUM(CASE WHEN i.status IN ('Pending','Assigned','In Progress') THEN 1 ELSE 0 END) as active_cnt, " +
            "SUM(CASE WHEN i.status = 'Resolved' THEN 1 ELSE 0 END) as done_cnt, " +
            "AVG(CASE WHEN i.user_rating > 0 THEN i.user_rating ELSE NULL END) as avg_rating " +
            "FROM technicians t " +
            "LEFT JOIN issues i ON t.id = i.assigned_technician_id " +
            "GROUP BY t.id ORDER BY t.category, t.name");
        while (rs.next()) {
            totalTech++;
            boolean active = rs.getInt("active") == 1;
            if (active) activeTech++; else inactiveTech++;
            int actCnt = rs.getInt("active_cnt");
            int doneCnt = rs.getInt("done_cnt");
            totalOpenTasks += actCnt;
            totalCompletedTasks += doneCnt;
            double avgR = rs.getDouble("avg_rating");
            boolean hasR = !rs.wasNull();

            Map<String, String> m = new HashMap<>();
            m.put("id", String.valueOf(rs.getInt("id")));
            m.put("ref", String.format("#%04d", rs.getInt("id")));
            m.put("name", rs.getString("name"));
            m.put("category", rs.getString("category"));
            m.put("phone", rs.getString("phone_number"));
            m.put("active", active ? "1" : "0");
            m.put("activeTasks", String.valueOf(actCnt));
            m.put("doneTasks", String.valueOf(doneCnt));
            m.put("avgRating", hasR ? String.format(java.util.Locale.US, "%.1f", avgR) : "—");
            techs.add(m);
        }

        ResultSet rsTasks = st.executeQuery(
            "SELECT id, assigned_technician_id, title, category, location, description, status, updated_at " +
            "FROM issues WHERE assigned_technician_id IS NOT NULL ORDER BY FIELD(status,'In Progress','Assigned','Pending','Resolved','Rejected'), updated_at DESC");
        while (rsTasks.next()) {
            int tid = rsTasks.getInt("assigned_technician_id");
            Map<String, String> tm = new HashMap<>();
            tm.put("ref", String.format("#%04d", rsTasks.getInt("id")));
            tm.put("title", rsTasks.getString("title"));
            tm.put("category", rsTasks.getString("category"));
            tm.put("location", rsTasks.getString("location"));
            tm.put("description", rsTasks.getString("description") != null ? rsTasks.getString("description") : "");
            tm.put("status", rsTasks.getString("status"));
            tm.put("updated", ccDateStr(rsTasks.getTimestamp("updated_at")));
            tasksByTech.computeIfAbsent(tid, k -> new ArrayList<>()).add(tm);
        }
    } catch (Exception e) { e.printStackTrace(); }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Maintenance Staff &amp; Tasks — CampusCare Admin</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/admin-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Maintenance Staff"/>
            <jsp:param name="sectionLabel" value="Admin Operations"/>
        </jsp:include>

        <main class="cc-page-container">
            <div class="cc-page-head">
                <div>
                    <h1>Maintenance Staff &amp; Task Workload</h1>
                    <p>Manage specialist technicians, track active assigned complaints, and monitor repair performance.</p>
                </div>
                <div class="cc-page-actions">
                    <a href="<%= ctx %>/admin-dashboard.jsp" class="cc-btn cc-btn-outline">
                        <i class="fas fa-arrow-left"></i> Command Center
                    </a>
                    <button type="button" class="cc-btn cc-btn-primary" onclick="openAddModal()">
                        <i class="fas fa-plus"></i> Add Technician
                    </button>
                </div>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <!-- Bento KPI Row -->
            <div class="cc-kpi-row" style="margin-bottom:1.125rem;">
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Total Staff</span>
                        <span class="cc-kpi-icon navy"><i class="fas fa-hard-hat"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= totalTech %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Active Available</span>
                        <span class="cc-kpi-icon green"><i class="fas fa-check-circle"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= activeTech %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Inactive</span>
                        <span class="cc-kpi-icon amber"><i class="fas fa-pause-circle"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= inactiveTech %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Active Tasks</span>
                        <span class="cc-kpi-icon progress"><i class="fas fa-wrench"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= totalOpenTasks %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Completed Repairs</span>
                        <span class="cc-kpi-icon blue"><i class="fas fa-clipboard-check"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= totalCompletedTasks %></div>
                </div>
            </div>

            <!-- Staff Directory & Task Table -->
            <section class="cc-card">
                <div class="cc-card-header">
                    <div>
                        <div class="cc-card-title"><i class="fas fa-users-gear"></i> Specialist Roster &amp; Assigned Workloads</div>
                        <div class="cc-card-subtitle">Click "Tasks" on any technician to view their assigned maintenance queue</div>
                    </div>
                </div>

                <% if (!techs.isEmpty()) { %>
                <div class="cc-toolbar">
                    <div class="cc-input-wrap cc-input-icon-left cc-search-box">
                        <i class="fas fa-search cc-input-prefix-icon"></i>
                        <input type="search" id="techSearch" class="cc-input" placeholder="Search technician name, phone, or category...">
                    </div>
                    <select id="techCatFilter" class="cc-select cc-filter-select" aria-label="Filter by category">
                        <option value="all">All Categories</option>
                        <option value="IT & Network">IT &amp; Network</option>
                        <option value="Electrical">Electrical</option>
                        <option value="Plumbing">Plumbing</option>
                        <option value="Infrastructure">Infrastructure</option>
                        <option value="Cleanliness">Cleanliness</option>
                        <option value="Other">Other</option>
                    </select>
                    <select id="techStatusFilter" class="cc-select cc-filter-select" aria-label="Filter by availability">
                        <option value="all">All Availability</option>
                        <option value="Active">Active</option>
                        <option value="Inactive">Inactive</option>
                    </select>
                    <button type="button" id="techFilterReset" class="cc-btn cc-btn-ghost cc-btn-sm">
                        <i class="fas fa-rotate-left"></i> Reset
                    </button>
                </div>
                <% } %>

                <% if (techs.isEmpty()) { %>
                    <div class="cc-empty">
                        <div class="cc-empty-icon"><i class="fas fa-hard-hat"></i></div>
                        <h3>No technicians registered</h3>
                        <p>Add maintenance specialists so admins can dispatch issues by category.</p>
                        <button type="button" class="cc-btn cc-btn-primary" onclick="openAddModal()">
                            <i class="fas fa-plus"></i> Add First Technician
                        </button>
                    </div>
                <% } else { %>
                    <div class="cc-table-wrap cc-desktop-table-only">
                        <table class="cc-table">
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>Technician</th>
                                    <th>Trade Category</th>
                                    <th>Contact</th>
                                    <th>Workload</th>
                                    <th>Avg Rating</th>
                                    <th>Availability</th>
                                    <th style="text-align:right;">Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, String> t : techs) {
                                    int tid = Integer.parseInt(t.get("id"));
                                    boolean isAct = "1".equals(t.get("active"));
                                    String availLabel = isAct ? "Active" : "Inactive";
                                    String searchBlob = t.get("ref") + " " + t.get("name") + " " + t.get("category") + " " + t.get("phone");
                                %>
                                <tr class="tech-row"
                                    data-search="<%= ccEsc(searchBlob) %>"
                                    data-category="<%= ccEsc(t.get("category")) %>"
                                    data-availability="<%= availLabel %>">
                                    <td><span class="cc-mono" style="font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(t.get("ref")) %></span></td>
                                    <td style="font-weight:600;"><%= ccEsc(t.get("name")) %></td>
                                    <td><span class="cc-tag cc-tag-blue"><%= ccEsc(t.get("category")) %></span></td>
                                    <td>
                                        <a href="tel:<%= ccEsc(t.get("phone")) %>" style="font-weight:600;font-size:0.85rem;">
                                            <i class="fas fa-phone"></i> <%= ccEsc(t.get("phone")) %>
                                        </a>
                                    </td>
                                    <td>
                                        <span class="cc-tag cc-tabular" style="margin-right:0.25rem;"><%= t.get("activeTasks") %> active</span>
                                        <span class="cc-tag cc-tag-green cc-tabular"><%= t.get("doneTasks") %> done</span>
                                    </td>
                                    <td class="cc-tabular" style="font-weight:600;color:var(--cc-navy);"><%= ccEsc(t.get("avgRating")) %> ★</td>
                                    <td>
                                        <span class="cc-badge <%= isAct ? "cc-status-resolved" : "cc-status-pending" %>">
                                            <span class="cc-badge-dot"></span><%= availLabel %>
                                        </span>
                                    </td>
                                    <td style="text-align:right;">
                                        <div style="display:inline-flex;gap:0.4rem;align-items:center;">
                                            <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm" onclick="openTechTasksModal(<%= tid %>, '<%= ccEsc(t.get("name")) %>', '<%= ccEsc(t.get("category")) %>')">
                                                <i class="fas fa-list-check"></i> Tasks
                                            </button>
                                            <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                                onclick="openEditModal(this)"
                                                data-id="<%= tid %>"
                                                data-name="<%= ccEsc(t.get("name")) %>"
                                                data-category="<%= ccEsc(t.get("category")) %>"
                                                data-phone="<%= ccEsc(t.get("phone")) %>"
                                                data-active="<%= t.get("active") %>">
                                                <i class="fas fa-edit"></i> Edit
                                            </button>
                                            <form id="deleteTechForm_<%= tid %>" action="<%= ctx %>/TechnicianServlet" method="post" style="display:inline;">
                                                <jsp:include page="includes/csrf-field.jsp"/>
                                                <input type="hidden" name="action" value="delete">
                                                <input type="hidden" name="techId" value="<%= tid %>">
                                                <button type="button" class="cc-btn cc-btn-danger cc-btn-sm" onclick="openDeleteModal(<%= tid %>, '<%= ccEsc(t.get("name")) %>')" title="Delete technician">
                                                    <i class="fas fa-trash-alt"></i>
                                                </button>
                                            </form>
                                        </div>
                                    </td>
                                </tr>
                                <% } %>
                            </tbody>
                        </table>
                    </div>

                    <!-- Mobile Cards -->
                    <div class="cc-mobile-cards">
                        <% for (Map<String, String> t : techs) {
                            int tid = Integer.parseInt(t.get("id"));
                            boolean isAct = "1".equals(t.get("active"));
                            String availLabel = isAct ? "Active" : "Inactive";
                        %>
                        <div class="cc-mobile-item tech-card">
                            <div class="cc-mobile-item-head">
                                <div>
                                    <span class="cc-mono" style="font-size:0.75rem;font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(t.get("ref")) %> &bull; <%= ccEsc(t.get("category")) %></span>
                                    <strong style="display:block;font-size:0.95rem;"><%= ccEsc(t.get("name")) %></strong>
                                </div>
                                <span class="cc-badge <%= isAct ? "cc-status-resolved" : "cc-status-pending" %>"><span class="cc-badge-dot"></span><%= availLabel %></span>
                            </div>
                            <div class="cc-mobile-item-grid">
                                <div><strong style="color:var(--cc-text);">Phone:</strong> <a href="tel:<%= ccEsc(t.get("phone")) %>"><%= ccEsc(t.get("phone")) %></a></div>
                                <div><strong style="color:var(--cc-text);">Rating:</strong> <%= ccEsc(t.get("avgRating")) %> ★</div>
                                <div><strong style="color:var(--cc-text);">Active Tasks:</strong> <%= t.get("activeTasks") %></div>
                                <div><strong style="color:var(--cc-text);">Completed:</strong> <%= t.get("doneTasks") %></div>
                            </div>
                            <div class="cc-mobile-item-actions">
                                <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm" style="flex:1;" onclick="openTechTasksModal(<%= tid %>, '<%= ccEsc(t.get("name")) %>', '<%= ccEsc(t.get("category")) %>')">
                                    <i class="fas fa-list-check"></i> Tasks
                                </button>
                                <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                    onclick="openEditModal(this)"
                                    data-id="<%= tid %>"
                                    data-name="<%= ccEsc(t.get("name")) %>"
                                    data-category="<%= ccEsc(t.get("category")) %>"
                                    data-phone="<%= ccEsc(t.get("phone")) %>"
                                    data-active="<%= t.get("active") %>">
                                    <i class="fas fa-edit"></i> Edit
                                </button>
                                <button type="button" class="cc-btn cc-btn-danger cc-btn-sm" onclick="openDeleteModal(<%= tid %>, '<%= ccEsc(t.get("name")) %>')">
                                    <i class="fas fa-trash-alt"></i>
                                </button>
                            </div>
                        </div>
                        <% } %>
                    </div>

                    <div id="techEmptyFilter" class="cc-empty" style="display:none;">
                        <div class="cc-empty-icon"><i class="fas fa-filter-circle-xmark"></i></div>
                        <h3>No matching technicians</h3>
                        <p>Try clearing your search or category filter.</p>
                    </div>

                    <div class="cc-pagination">
                        <span id="techPageInfo" class="cc-tabular"></span>
                        <div id="techPageBtns" class="cc-page-btns"></div>
                    </div>
                <% } %>
            </section>
        </main>
    </div>
</div>

<!-- Hidden Per-Technician Task Queues (rendered from real DB rows) -->
<div style="display:none;" aria-hidden="true">
    <% for (Map<String, String> t : techs) {
        int tid = Integer.parseInt(t.get("id"));
        List<Map<String, String>> tTasks = tasksByTech.getOrDefault(tid, Collections.emptyList());
    %>
    <div id="techTasksData_<%= tid %>">
        <% if (tTasks.isEmpty()) { %>
            <div class="cc-empty" style="padding:2rem 1rem;">
                <div class="cc-empty-icon"><i class="fas fa-clipboard"></i></div>
                <h3>No assigned tasks</h3>
                <p>This technician currently has no complaints assigned from the Command Center.</p>
            </div>
        <% } else { %>
            <div style="display:flex;flex-direction:column;gap:0.75rem;">
                <% for (Map<String, String> tk : tTasks) { %>
                <div class="cc-detail-box" style="padding:0.95rem;">
                    <div style="display:flex;align-items:center;justify-content:space-between;gap:0.5rem;flex-wrap:wrap;margin-bottom:0.4rem;">
                        <span class="cc-mono" style="font-weight:700;color:var(--cc-navy);"><%= ccEsc(tk.get("ref")) %> &bull; <%= ccEsc(tk.get("updated")) %></span>
                        <span class="cc-badge <%= ccStatusClass(tk.get("status")) %>"><span class="cc-badge-dot"></span><%= ccEsc(tk.get("status")) %></span>
                    </div>
                    <strong style="display:block;font-size:0.925rem;margin-bottom:0.25rem;"><%= ccEsc(tk.get("title")) %></strong>
                    <div style="font-size:0.8rem;color:var(--cc-text-secondary);margin-bottom:0.35rem;">
                        <i class="fas fa-map-marker-alt"></i> <%= ccEsc(tk.get("location")) %>
                    </div>
                    <% if (!tk.get("description").isEmpty()) { %>
                        <div style="font-size:0.8rem;color:var(--cc-text-secondary);"><%= ccEsc(tk.get("description")) %></div>
                    <% } %>
                </div>
                <% } %>
            </div>
        <% } %>
    </div>
    <% } %>
</div>

<!-- Technician Assigned Tasks Modal -->
<div class="cc-modal-backdrop" id="techTasksModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="techTasksHeading">
        <div class="cc-modal-header">
            <h3 id="techTasksHeading"><i class="fas fa-list-check"></i> <span>Assigned Tasks</span></h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('techTasksModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div id="techTasksContent"></div>
            <div class="cc-form-actions">
                <a href="<%= ctx %>/admin-dashboard.jsp" class="cc-btn cc-btn-tonal">Manage Status in Command Center</a>
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('techTasksModal')">Close</button>
            </div>
        </div>
    </div>
</div>

<!-- Add Technician Modal -->
<div class="cc-modal-backdrop" id="addModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="addTechHeading">
        <div class="cc-modal-header">
            <h3 id="addTechHeading"><i class="fas fa-user-plus"></i> Add Maintenance Technician</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('addModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div id="addErrorMsg" class="cc-alert cc-alert-error" style="display:none;"><i class="fas fa-circle-exclamation"></i> <span></span></div>
            <form action="<%= ctx %>/TechnicianServlet" method="post" onsubmit="return validateTechForm('add')">
                <jsp:include page="includes/csrf-field.jsp"/>
                <input type="hidden" name="action" value="add">
                <div class="cc-field">
                    <label for="addName" class="cc-label">Technician Name <span class="cc-req">*</span></label>
                    <input type="text" name="name" id="addName" class="cc-input" placeholder="e.g. Ramesh Kumar" required>
                </div>
                <div class="cc-field">
                    <label for="addCategory" class="cc-label">Trade Category <span class="cc-req">*</span></label>
                    <select name="category" id="addCategory" class="cc-select" required>
                        <option value="">Select category</option>
                        <option value="IT &amp; Network">IT &amp; Network</option>
                        <option value="Electrical">Electrical</option>
                        <option value="Plumbing">Plumbing</option>
                        <option value="Infrastructure">Infrastructure</option>
                        <option value="Cleanliness">Cleanliness</option>
                        <option value="Other">Other</option>
                    </select>
                </div>
                <div class="cc-form-grid">
                    <div class="cc-field">
                        <label for="addPhone" class="cc-label">Phone Number <span class="cc-req">*</span></label>
                        <input type="tel" name="phone_number" id="addPhone" class="cc-input" placeholder="+91 98765 00000" required>
                    </div>
                    <div class="cc-field">
                        <label for="addActive" class="cc-label">Availability</label>
                        <select name="active" id="addActive" class="cc-select">
                            <option value="1">Active</option>
                            <option value="0">Inactive</option>
                        </select>
                    </div>
                </div>
                <div class="cc-form-actions">
                    <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('addModal')">Cancel</button>
                    <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-save"></i> Add Technician</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Edit Technician Modal -->
<div class="cc-modal-backdrop" id="editModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="editTechHeading">
        <div class="cc-modal-header">
            <h3 id="editTechHeading"><i class="fas fa-user-pen"></i> Edit Maintenance Technician</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('editModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div id="editErrorMsg" class="cc-alert cc-alert-error" style="display:none;"><i class="fas fa-circle-exclamation"></i> <span></span></div>
            <form action="<%= ctx %>/TechnicianServlet" method="post" onsubmit="return validateTechForm('edit')">
                <jsp:include page="includes/csrf-field.jsp"/>
                <input type="hidden" name="action" value="edit">
                <input type="hidden" name="techId" id="editTechId">
                <div class="cc-field">
                    <label for="editName" class="cc-label">Technician Name <span class="cc-req">*</span></label>
                    <input type="text" name="name" id="editName" class="cc-input" required>
                </div>
                <div class="cc-field">
                    <label for="editCategory" class="cc-label">Trade Category <span class="cc-req">*</span></label>
                    <select name="category" id="editCategory" class="cc-select" required>
                        <option value="IT &amp; Network">IT &amp; Network</option>
                        <option value="Electrical">Electrical</option>
                        <option value="Plumbing">Plumbing</option>
                        <option value="Infrastructure">Infrastructure</option>
                        <option value="Cleanliness">Cleanliness</option>
                        <option value="Other">Other</option>
                    </select>
                </div>
                <div class="cc-form-grid">
                    <div class="cc-field">
                        <label for="editPhone" class="cc-label">Phone Number <span class="cc-req">*</span></label>
                        <input type="tel" name="phone_number" id="editPhone" class="cc-input" required>
                    </div>
                    <div class="cc-field">
                        <label for="editActive" class="cc-label">Availability</label>
                        <select name="active" id="editActive" class="cc-select">
                            <option value="1">Active</option>
                            <option value="0">Inactive</option>
                        </select>
                    </div>
                </div>
                <div class="cc-form-actions">
                    <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('editModal')">Cancel</button>
                    <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-save"></i> Save Changes</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Delete Technician Modal -->
<div class="cc-modal-backdrop" id="deleteModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="deleteTechHeading">
        <div class="cc-modal-header">
            <h3 id="deleteTechHeading"><i class="fas fa-triangle-exclamation" style="color:var(--cc-danger);"></i> Delete Technician</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('deleteModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p id="deleteTechConfirmMsg" style="font-size:0.9rem;color:var(--cc-text-secondary);">
                Are you sure you want to permanently remove this technician?
            </p>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('deleteModal')">Cancel</button>
                <button type="button" class="cc-btn cc-btn-danger-solid" onclick="confirmDelete()">
                    <i class="fas fa-trash-alt"></i> Delete Technician
                </button>
            </div>
        </div>
    </div>
</div>

<script>
var techToDelete = null;

document.addEventListener('DOMContentLoaded', function() {
    if (document.querySelector('.tech-row')) {
        CampusCare.initDataView({
            rowSelector: '.tech-row',
            cardSelector: '.tech-card',
            searchId: 'techSearch',
            filters: [
                { id: 'techCatFilter', attr: 'category' },
                { id: 'techStatusFilter', attr: 'availability' }
            ],
            resetId: 'techFilterReset',
            emptyId: 'techEmptyFilter',
            infoId: 'techPageInfo',
            pageBtnsId: 'techPageBtns',
            pageSize: 10
        });
    }
});

function openTechTasksModal(tid, name, category) {
    var heading = document.querySelector('#techTasksHeading span');
    if (heading) heading.textContent = name + ' (' + category + ') — Assigned Tasks';
    var src = document.getElementById('techTasksData_' + tid);
    document.getElementById('techTasksContent').innerHTML = src ? src.innerHTML : '';
    CampusCare.openModal('techTasksModal');
}

function openAddModal() {
    document.getElementById('addErrorMsg').style.display = 'none';
    CampusCare.openModal('addModal');
}

function openEditModal(btn) {
    var d = btn.dataset;
    document.getElementById('editErrorMsg').style.display = 'none';
    document.getElementById('editTechId').value = d.id;
    document.getElementById('editName').value = d.name;
    document.getElementById('editCategory').value = d.category;
    document.getElementById('editPhone').value = d.phone;
    document.getElementById('editActive').value = d.active;
    CampusCare.openModal('editModal');
}

function openDeleteModal(id, name) {
    techToDelete = id;
    document.getElementById('deleteTechConfirmMsg').textContent =
        'Are you sure you want to permanently remove ' + (name || 'this technician') + '? Assigned tickets will become unassigned.';
    CampusCare.openModal('deleteModal');
}

function confirmDelete() {
    if (techToDelete) {
        document.getElementById('deleteTechForm_' + techToDelete).submit();
    }
}

function validateTechForm(type) {
    var name = document.getElementById(type + 'Name').value;
    var phone = document.getElementById(type + 'Phone').value;
    var errorDiv = document.getElementById(type + 'ErrorMsg');
    var errorSpan = errorDiv.querySelector('span');

    var nameRegex = /^[a-zA-Z\s]{2,50}$/;
    var phoneRegex = /^\+?[0-9\s]{10,}$/;

    if (!nameRegex.test(name.trim())) {
        errorSpan.textContent = 'Name must contain only letters and spaces (2–50 characters).';
        errorDiv.style.display = 'flex';
        return false;
    }
    if (!phoneRegex.test(phone.trim())) {
        errorSpan.textContent = 'Phone number must be at least 10 digits with no letters.';
        errorDiv.style.display = 'flex';
        return false;
    }
    errorDiv.style.display = 'none';
    return true;
}
</script>
</body>
</html>
