<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="includes/helpers.jspf" %>
<%
    if (session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    if ("admin".equals(session.getAttribute("userRole"))) {
        response.sendRedirect(request.getContextPath() + "/admin-dashboard.jsp");
        return;
    }
    int userId = (Integer) session.getAttribute("userId");
    String userName = String.valueOf(session.getAttribute("userName"));
    String userDept = "";
    String ctx = request.getContextPath();

    int totalIssues = 0, pendingIssues = 0, assignedIssues = 0, inProgressIssues = 0, resolvedIssues = 0, rejectedIssues = 0;
    List<Map<String, String>> recentIssues = new ArrayList<>();
    List<String[]> activityFeed = new ArrayList<>();

    try (Connection conn = DBConnection.getConnection()) {
        PreparedStatement pstUser = conn.prepareStatement("SELECT department FROM users WHERE id = ?");
        pstUser.setInt(1, userId);
        ResultSet rsUser = pstUser.executeQuery();
        if (rsUser.next() && rsUser.getString("department") != null) {
            userDept = rsUser.getString("department");
        }

        PreparedStatement pst = conn.prepareStatement("SELECT status, COUNT(*) as count FROM issues WHERE user_id = ? GROUP BY status");
        pst.setInt(1, userId);
        ResultSet rs = pst.executeQuery();
        while (rs.next()) {
            String status = rs.getString("status");
            int count = rs.getInt("count");
            totalIssues += count;
            if ("Pending".equals(status)) pendingIssues += count;
            else if ("Assigned".equals(status)) assignedIssues += count;
            else if ("In Progress".equals(status)) inProgressIssues += count;
            else if ("Resolved".equals(status)) resolvedIssues += count;
            else if ("Rejected".equals(status)) rejectedIssues += count;
        }

        PreparedStatement pstRecent = conn.prepareStatement(
            "SELECT i.*, t.name as tech_name, t.phone_number as tech_phone " +
            "FROM issues i LEFT JOIN technicians t ON i.assigned_technician_id = t.id " +
            "WHERE i.user_id = ? ORDER BY i.updated_at DESC LIMIT 6");
        pstRecent.setInt(1, userId);
        ResultSet rsRec = pstRecent.executeQuery();
        while (rsRec.next()) {
            Map<String, String> row = new HashMap<>();
            int iid = rsRec.getInt("id");
            String st = rsRec.getString("status");
            String ttl = rsRec.getString("title");
            String techN = rsRec.getString("tech_name");
            String remark = rsRec.getString("admin_remark");
            int uRating = rsRec.getInt("user_rating");

            row.put("id", String.valueOf(iid));
            row.put("ref", String.format("#%04d", iid));
            row.put("title", ttl);
            row.put("category", rsRec.getString("category"));
            row.put("location", rsRec.getString("location"));
            row.put("description", rsRec.getString("description") != null ? rsRec.getString("description") : "");
            row.put("status", st);
            row.put("remark", remark != null ? remark : "");
            row.put("techName", techN != null ? techN : "");
            row.put("techPhone", rsRec.getString("tech_phone") != null ? rsRec.getString("tech_phone") : "");
            row.put("image", rsRec.getString("image_path") != null ? rsRec.getString("image_path") : "");
            row.put("rating", String.valueOf(uRating));
            row.put("feedback", rsRec.getString("user_feedback") != null ? rsRec.getString("user_feedback") : "");
            row.put("created", ccDateStr(rsRec.getTimestamp("created_at")));
            row.put("updated", ccDateTimeStr(rsRec.getTimestamp("updated_at")));
            recentIssues.add(row);

            if (activityFeed.size() < 5) {
                if ("Resolved".equals(st) && uRating == 0) {
                    activityFeed.add(new String[]{"fa-star", "amber", "Feedback needed on " + row.get("ref"), ttl + " was resolved."});
                } else if (techN != null && !techN.isEmpty()) {
                    activityFeed.add(new String[]{"fa-user-gear", "blue", row.get("ref") + " assigned to " + techN, ttl + " (" + st + ")"});
                } else if (remark != null && !remark.trim().isEmpty()) {
                    activityFeed.add(new String[]{"fa-comment-dots", "navy", "Admin note on " + row.get("ref"), remark});
                } else {
                    activityFeed.add(new String[]{"fa-ticket", "progress", row.get("ref") + " • " + st, ttl});
                }
            }
        }

        // Check for unrated resolved issues
        PreparedStatement pst2 = conn.prepareStatement(
            "SELECT id, title FROM issues WHERE user_id = ? AND status = 'Resolved' AND (user_rating = 0 OR user_rating IS NULL) ORDER BY updated_at DESC LIMIT 1"
        );
        pst2.setInt(1, userId);
        ResultSet rs2 = pst2.executeQuery();
        if (rs2.next()) {
            request.setAttribute("unratedIssueId", rs2.getInt("id"));
            request.setAttribute("unratedIssueTitle", rs2.getString("title"));
        }
    } catch (Exception e) { e.printStackTrace(); }

    int activeProgress = assignedIssues + inProgressIssues;
    int resolutionRate = totalIssues > 0 ? Math.round((resolvedIssues * 100.0f) / totalIssues) : 0;
    boolean isFacultyOrStaff = "Faculty".equalsIgnoreCase(userDept) || "Staff".equalsIgnoreCase(userDept);
    String portalSubtitle = isFacultyOrStaff ? ("Faculty & Staff Workspace" + (!userDept.isEmpty() ? " • " + userDept : "")) : ("Student Workspace" + (!userDept.isEmpty() ? " • " + userDept : ""));
    String topSectionLabel = isFacultyOrStaff ? "Faculty Portal" : "Student Portal";

    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Dashboard — CampusCare</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/user-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Dashboard"/>
            <jsp:param name="sectionLabel" value="<%= topSectionLabel %>"/>
        </jsp:include>

        <main class="cc-page-container">
            <jsp:include page="includes/toast-alerts.jsp"/>

            <!-- Bento Grid Layout -->
            <div class="cc-bento">
                <!-- Welcome Bento Card (8 cols) -->
                <section class="cc-card cc-card-hero cc-span-8" style="padding:1.625rem;justify-content:space-between;">
                    <div style="display:flex;align-items:flex-start;justify-content:space-between;gap:1rem;flex-wrap:wrap;">
                        <div>
                            <span class="cc-tag" style="background:rgba(255,255,255,0.14);color:#FFFFFF;border-color:rgba(255,255,255,0.2);margin-bottom:0.75rem;">
                                <i class="fas <%= isFacultyOrStaff ? "fa-chalkboard-user" : "fa-graduation-cap" %>"></i>
                                <%= ccEsc(portalSubtitle) %>
                            </span>
                            <h1 style="font-size:1.5rem;font-weight:700;color:#FFFFFF;margin-bottom:0.35rem;">
                                Welcome back, <%= ccEsc(userName) %>
                            </h1>
                            <p style="font-size:0.875rem;max-width:520px;">
                                Report campus facility faults, monitor assigned technicians, and track resolution updates in real time.
                            </p>
                        </div>
                    </div>
                    <div style="display:flex;gap:0.75rem;flex-wrap:wrap;margin-top:1.35rem;">
                        <a href="<%= ctx %>/report-issue.jsp" class="cc-btn" style="background:#FFFFFF;color:var(--cc-navy);">
                            <i class="fas fa-plus-circle"></i> Report New Issue
                        </a>
                        <a href="<%= ctx %>/my-complaints.jsp" class="cc-btn" style="background:rgba(255,255,255,0.14);color:#FFFFFF;border-color:rgba(255,255,255,0.22);">
                            <i class="fas fa-list-check"></i> Track All Complaints
                        </a>
                    </div>
                </section>

                <!-- Complaint Status Overview Bento Card (4 cols) -->
                <section class="cc-card cc-span-4">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-chart-pie"></i> Status Overview</div>
                            <div class="cc-card-subtitle">Your complaint completion rate</div>
                        </div>
                        <span class="cc-tag cc-tag-green cc-tabular"><%= resolutionRate %>% resolved</span>
                    </div>
                    <div class="cc-card-body" style="display:flex;flex-direction:column;gap:0.75rem;justify-content:center;">
                        <div>
                            <div style="display:flex;justify-content:space-between;font-size:0.775rem;margin-bottom:0.25rem;">
                                <span style="color:var(--cc-text-secondary);">Resolved</span>
                                <strong class="cc-tabular"><%= resolvedIssues %> / <%= totalIssues %></strong>
                            </div>
                            <div class="cc-progress-track">
                                <div class="cc-progress-fill success" style="width:<%= totalIssues > 0 ? (resolvedIssues * 100 / totalIssues) : 0 %>%;"></div>
                            </div>
                        </div>
                        <div>
                            <div style="display:flex;justify-content:space-between;font-size:0.775rem;margin-bottom:0.25rem;">
                                <span style="color:var(--cc-text-secondary);">Active (Assigned / In Progress)</span>
                                <strong class="cc-tabular"><%= activeProgress %></strong>
                            </div>
                            <div class="cc-progress-track">
                                <div class="cc-progress-fill progress" style="width:<%= totalIssues > 0 ? (activeProgress * 100 / totalIssues) : 0 %>%;"></div>
                            </div>
                        </div>
                        <div>
                            <div style="display:flex;justify-content:space-between;font-size:0.775rem;margin-bottom:0.25rem;">
                                <span style="color:var(--cc-text-secondary);">Pending Triage</span>
                                <strong class="cc-tabular"><%= pendingIssues %></strong>
                            </div>
                            <div class="cc-progress-track">
                                <div class="cc-progress-fill warning" style="width:<%= totalIssues > 0 ? (pendingIssues * 100 / totalIssues) : 0 %>%;"></div>
                            </div>
                        </div>
                    </div>
                </section>

                <!-- KPI Strip (12 cols) -->
                <div class="cc-span-12 cc-kpi-row">
                    <a href="<%= ctx %>/my-complaints.jsp" class="cc-kpi-card" style="text-decoration:none;">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Total Complaints</span>
                            <span class="cc-kpi-icon navy"><i class="fas fa-folder-open"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= totalIssues %></div>
                        <div class="cc-kpi-foot">All submitted tickets</div>
                    </a>

                    <a href="<%= ctx %>/my-complaints.jsp?status=Pending" class="cc-kpi-card" style="text-decoration:none;">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Pending</span>
                            <span class="cc-kpi-icon amber"><i class="fas fa-clock"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= pendingIssues %></div>
                        <div class="cc-kpi-foot">Awaiting admin review</div>
                    </a>

                    <a href="<%= ctx %>/my-complaints.jsp?status=In%20Progress" class="cc-kpi-card" style="text-decoration:none;">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">In Progress</span>
                            <span class="cc-kpi-icon progress"><i class="fas fa-wrench"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= activeProgress %></div>
                        <div class="cc-kpi-foot"><%= assignedIssues %> assigned • <%= inProgressIssues %> active</div>
                    </a>

                    <a href="<%= ctx %>/my-complaints.jsp?status=Resolved" class="cc-kpi-card" style="text-decoration:none;">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Resolved</span>
                            <span class="cc-kpi-icon green"><i class="fas fa-circle-check"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= resolvedIssues %></div>
                        <div class="cc-kpi-foot"><%= rejectedIssues > 0 ? (rejectedIssues + " rejected") : "Completed repairs" %></div>
                    </a>
                </div>

                <!-- Recent Activity Table (8 cols) -->
                <section class="cc-card cc-span-8">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-clock-rotate-left"></i> Recent Complaint Activity</div>
                            <div class="cc-card-subtitle">Click any complaint to inspect timeline and details</div>
                        </div>
                        <a href="<%= ctx %>/my-complaints.jsp" class="cc-btn cc-btn-tonal cc-btn-sm">View all</a>
                    </div>

                    <% if (recentIssues.isEmpty()) { %>
                        <div class="cc-empty">
                            <div class="cc-empty-icon"><i class="fas fa-inbox"></i></div>
                            <h3>No complaints submitted yet</h3>
                            <p>Report a maintenance or infrastructure problem and track its progress here.</p>
                            <a href="<%= ctx %>/report-issue.jsp" class="cc-btn cc-btn-primary cc-btn-sm">
                                <i class="fas fa-plus"></i> Submit First Complaint
                            </a>
                        </div>
                    <% } else { %>
                        <div class="cc-table-wrap cc-desktop-table-only">
                            <table class="cc-table">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Complaint &amp; Location</th>
                                        <th>Category</th>
                                        <th>Updated</th>
                                        <th>Status</th>
                                        <th style="text-align:right;">Details</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% for (Map<String, String> item : recentIssues) { %>
                                    <tr>
                                        <td><span class="cc-mono" style="font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %></span></td>
                                        <td>
                                            <span class="cc-issue-title"><%= ccEsc(item.get("title")) %></span>
                                            <span class="cc-issue-meta"><i class="fas fa-map-marker-alt"></i> <%= ccEsc(item.get("location")) %></span>
                                        </td>
                                        <td><span class="cc-tag"><%= ccEsc(item.get("category")) %></span></td>
                                        <td class="cc-tabular" style="color:var(--cc-text-secondary);font-size:0.8125rem;"><%= ccEsc(item.get("created")) %></td>
                                        <td><span class="cc-badge <%= ccStatusClass(item.get("status")) %>"><span class="cc-badge-dot"></span><%= ccEsc(item.get("status")) %></span></td>
                                        <td style="text-align:right;">
                                            <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                                onclick="openUserIssueDetail(this)"
                                                data-id="<%= ccEsc(item.get("id")) %>"
                                                data-ref="<%= ccEsc(item.get("ref")) %>"
                                                data-title="<%= ccEsc(item.get("title")) %>"
                                                data-category="<%= ccEsc(item.get("category")) %>"
                                                data-location="<%= ccEsc(item.get("location")) %>"
                                                data-description="<%= ccEsc(item.get("description")) %>"
                                                data-status="<%= ccEsc(item.get("status")) %>"
                                                data-remark="<%= ccEsc(item.get("remark")) %>"
                                                data-tech-name="<%= ccEsc(item.get("techName")) %>"
                                                data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                                data-image="<%= ccEsc(item.get("image")) %>"
                                                data-rating="<%= ccEsc(item.get("rating")) %>"
                                                data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                                data-created="<%= ccEsc(item.get("created")) %>"
                                                data-updated="<%= ccEsc(item.get("updated")) %>">
                                                <i class="fas fa-eye"></i> Track
                                            </button>
                                        </td>
                                    </tr>
                                    <% } %>
                                </tbody>
                            </table>
                        </div>

                        <div class="cc-mobile-cards">
                            <% for (Map<String, String> item : recentIssues) { %>
                            <div class="cc-mobile-item">
                                <div class="cc-mobile-item-head">
                                    <div>
                                        <span class="cc-mono" style="font-size:0.75rem;font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %></span>
                                        <strong style="display:block;font-size:0.9rem;"><%= ccEsc(item.get("title")) %></strong>
                                    </div>
                                    <span class="cc-badge <%= ccStatusClass(item.get("status")) %>"><span class="cc-badge-dot"></span><%= ccEsc(item.get("status")) %></span>
                                </div>
                                <div style="font-size:0.78rem;color:var(--cc-text-secondary);">
                                    <i class="fas fa-map-marker-alt"></i> <%= ccEsc(item.get("location")) %> &bull; <%= ccEsc(item.get("category")) %>
                                </div>
                                <div class="cc-mobile-item-actions">
                                    <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm cc-btn-block"
                                        onclick="openUserIssueDetail(this)"
                                        data-id="<%= ccEsc(item.get("id")) %>"
                                        data-ref="<%= ccEsc(item.get("ref")) %>"
                                        data-title="<%= ccEsc(item.get("title")) %>"
                                        data-category="<%= ccEsc(item.get("category")) %>"
                                        data-location="<%= ccEsc(item.get("location")) %>"
                                        data-description="<%= ccEsc(item.get("description")) %>"
                                        data-status="<%= ccEsc(item.get("status")) %>"
                                        data-remark="<%= ccEsc(item.get("remark")) %>"
                                        data-tech-name="<%= ccEsc(item.get("techName")) %>"
                                        data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                        data-image="<%= ccEsc(item.get("image")) %>"
                                        data-rating="<%= ccEsc(item.get("rating")) %>"
                                        data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                        data-created="<%= ccEsc(item.get("created")) %>"
                                        data-updated="<%= ccEsc(item.get("updated")) %>">
                                        <i class="fas fa-route"></i> View Progress &amp; Details
                                    </button>
                                </div>
                            </div>
                            <% } %>
                        </div>
                    <% } %>
                </section>

                <!-- Notifications & Quick Feedback Bento (4 cols) -->
                <section class="cc-card cc-span-4">
                    <div class="cc-card-header">
                        <div>
                            <div class="cc-card-title"><i class="fas fa-bell"></i> Notifications</div>
                            <div class="cc-card-subtitle">Live status &amp; feedback updates</div>
                        </div>
                    </div>
                    <div class="cc-card-body" style="display:flex;flex-direction:column;gap:0.75rem;">
                        <% if (request.getAttribute("unratedIssueId") != null) { %>
                        <div class="cc-alert cc-alert-warning" style="margin-bottom:0.25rem;">
                            <i class="fas fa-star"></i>
                            <div>
                                <strong>Rate your resolved issue</strong>
                                <p style="font-size:0.775rem;margin:0.2rem 0 0.5rem;">"<%= ccEsc(String.valueOf(request.getAttribute("unratedIssueTitle"))) %>"</p>
                                <button type="button" class="cc-btn cc-btn-primary cc-btn-sm" onclick="CampusCare.openModal('autoRatingModal')">
                                    Rate Now
                                </button>
                            </div>
                        </div>
                        <% } %>

                        <% if (activityFeed.isEmpty()) { %>
                            <p style="font-size:0.85rem;color:var(--cc-text-secondary);text-align:center;padding:1.5rem 0;">
                                No notifications yet. Submit a request to start tracking updates.
                            </p>
                        <% } else {
                            for (String[] act : activityFeed) { %>
                            <div style="display:flex;align-items:flex-start;gap:0.75rem;padding:0.65rem;border-radius:var(--cc-radius-sm);background:var(--cc-surface-subtle);border:1px solid var(--cc-border);">
                                <span class="cc-kpi-icon <%= act[1] %>" style="width:32px;height:32px;font-size:0.8rem;">
                                    <i class="fas <%= act[0] %>"></i>
                                </span>
                                <div style="min-width:0;">
                                    <strong style="display:block;font-size:0.8rem;color:var(--cc-text);"><%= ccEsc(act[2]) %></strong>
                                    <span style="display:block;font-size:0.75rem;color:var(--cc-text-secondary);word-break:break-word;"><%= ccEsc(act[3]) %></span>
                                </div>
                            </div>
                        <%  }
                           } %>
                    </div>
                </section>
            </div>
        </main>
    </div>
</div>

<!-- Detail & Timeline Modal -->
<div class="cc-modal-backdrop" id="dashDetailModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="dashDetailTitle">
        <div class="cc-modal-header">
            <h3 id="dashDetailTitle"><i class="fas fa-ticket"></i> <span>Complaint Details</span></h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('dashDetailModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body" id="dashDetailBody"></div>
    </div>
</div>

<% if (request.getAttribute("unratedIssueId") != null) { %>
<!-- Auto Rating Modal -->
<div class="cc-modal-backdrop open" id="autoRatingModal" aria-hidden="false">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="autoRateHeading">
        <div class="cc-modal-header">
            <h3 id="autoRateHeading"><i class="fas fa-star" style="color:var(--cc-warning);"></i> Rate Resolution Quality</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('autoRatingModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p style="font-size:0.875rem;color:var(--cc-text-secondary);margin-bottom:1.125rem;">
                Your request <strong style="color:var(--cc-text);">"<%= ccEsc(String.valueOf(request.getAttribute("unratedIssueTitle"))) %>"</strong> has been resolved. Please rate the repair service.
            </p>
            <form action="<%= ctx %>/SubmitRatingServlet" method="post">
                <jsp:include page="includes/csrf-field.jsp"/>
                <input type="hidden" name="issueId" value="<%= request.getAttribute("unratedIssueId") %>">
                <input type="hidden" name="redirect" value="dashboard">
                <div class="cc-field">
                    <label class="cc-label">Rating (1 to 5 Stars) <span class="cc-req">*</span></label>
                    <div class="cc-star-rating">
                        <input type="radio" id="sstar5" name="rating" value="5" required>
                        <label for="sstar5" title="5 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="sstar4" name="rating" value="4">
                        <label for="sstar4" title="4 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="sstar3" name="rating" value="3">
                        <label for="sstar3" title="3 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="sstar2" name="rating" value="2">
                        <label for="sstar2" title="2 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="sstar1" name="rating" value="1">
                        <label for="sstar1" title="1 star"><i class="fas fa-star"></i></label>
                    </div>
                </div>
                <div class="cc-field">
                    <label for="autoRateFeedback" class="cc-label">Feedback Comments <span class="cc-opt">(optional)</span></label>
                    <textarea id="autoRateFeedback" name="feedback" class="cc-textarea" rows="3" placeholder="Share how the maintenance team handled this issue..."></textarea>
                </div>
                <div class="cc-form-actions">
                    <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('autoRatingModal')">Skip for now</button>
                    <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-check"></i> Submit Rating</button>
                </div>
            </form>
        </div>
    </div>
</div>
<% } %>

<script>
var CTX = '<%= ctx %>';
function openUserIssueDetail(btn) {
    var d = btn.dataset;
    var esc = CampusCare.escapeHtml;
    var titleEl = document.querySelector('#dashDetailTitle span');
    if (titleEl) titleEl.textContent = d.ref + ' — ' + d.title;

    var imgHtml = d.image
        ? '<div style="margin-top:1rem;"><span class="cc-label">Photo Evidence</span>' +
          '<img src="' + CTX + '/uploads/' + encodeURIComponent(d.image) + '" alt="Evidence photo" style="max-height:260px;border-radius:10px;border:1px solid var(--cc-border);"></div>'
        : '';

    var remarkHtml = d.remark
        ? '<div class="cc-remark-box" style="margin-top:1rem;"><strong style="display:block;font-size:0.75rem;text-transform:uppercase;margin-bottom:0.25rem;">Admin Resolution Remark</strong>' + esc(d.remark) + '</div>'
        : '';

    var ratingHtml = (d.rating && Number(d.rating) > 0)
        ? '<div class="cc-detail-box" style="margin-top:1rem;"><span>Your Satisfaction Rating</span><strong>' + esc(d.rating) + ' / 5 Stars</strong>' +
          (d.feedback ? '<p style="font-size:0.8125rem;color:var(--cc-text-secondary);margin-top:0.25rem;">' + esc(d.feedback) + '</p>' : '') + '</div>'
        : '';

    document.getElementById('dashDetailBody').innerHTML =
        '<div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:0.5rem;margin-bottom:1rem;">' +
            CampusCare.statusBadgeHtml(d.status) +
            '<span class="cc-tag">' + esc(d.category) + '</span>' +
        '</div>' +
        '<div class="cc-detail-grid" style="margin-bottom:1.125rem;">' +
            '<div class="cc-detail-box"><span>Location</span><strong>' + esc(d.location) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Assigned Technician</span><strong>' + (d.techName ? esc(d.techName) + (d.techPhone ? ' (' + esc(d.techPhone) + ')' : '') : 'Unassigned') + '</strong></div>' +
            '<div class="cc-detail-box"><span>Submitted</span><strong>' + esc(d.created) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Last Updated</span><strong>' + esc(d.updated) + '</strong></div>' +
        '</div>' +
        '<div class="cc-detail-box" style="margin-bottom:1.125rem;"><span>Description</span><strong>' +
            (d.description ? esc(d.description) : '<em style="color:var(--cc-text-muted);font-weight:400;">No additional description provided.</em>') +
        '</strong></div>' +
        '<div style="margin-bottom:0.5rem;"><span class="cc-label">Progress Timeline</span></div>' +
        CampusCare.buildTimelineHtml(d) +
        remarkHtml + imgHtml + ratingHtml +
        '<div class="cc-form-actions">' +
            '<a href="' + CTX + '/my-complaints.jsp" class="cc-btn cc-btn-tonal">Open Full Complaint Log</a>' +
            '<button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal(\'dashDetailModal\')">Close</button>' +
        '</div>';

    CampusCare.openModal('dashDetailModal');
}
</script>
</body>
</html>
