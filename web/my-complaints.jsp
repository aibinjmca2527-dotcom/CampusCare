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
    String ctx = request.getContextPath();
    String initialStatusFilter = request.getParameter("status");
    if (initialStatusFilter == null || initialStatusFilter.trim().isEmpty()) {
        initialStatusFilter = "all";
    }

    int totalCount = 0, activeCount = 0, resolvedCount = 0, unratedCount = 0;
    List<Map<String, String>> issues = new ArrayList<>();
    try (Connection conn = DBConnection.getConnection()) {
        PreparedStatement pst = conn.prepareStatement(
            "SELECT i.*, t.name as tech_name, t.phone_number as tech_phone " +
            "FROM issues i LEFT JOIN technicians t ON i.assigned_technician_id = t.id " +
            "WHERE i.user_id = ? ORDER BY i.created_at DESC");
        pst.setInt(1, userId);
        ResultSet rs = pst.executeQuery();
        while (rs.next()) {
            totalCount++;
            String status = rs.getString("status");
            int userRating = rs.getInt("user_rating");
            if ("Pending".equals(status) || "Assigned".equals(status) || "In Progress".equals(status)) activeCount++;
            if ("Resolved".equals(status)) {
                resolvedCount++;
                if (userRating == 0) unratedCount++;
            }

            Map<String, String> m = new HashMap<>();
            int iid = rs.getInt("id");
            m.put("id", String.valueOf(iid));
            m.put("ref", String.format("#%04d", iid));
            m.put("title", rs.getString("title"));
            m.put("category", rs.getString("category"));
            m.put("location", rs.getString("location"));
            m.put("description", rs.getString("description") != null ? rs.getString("description") : "");
            m.put("status", status);
            m.put("remark", rs.getString("admin_remark") != null ? rs.getString("admin_remark") : "");
            m.put("techName", rs.getString("tech_name") != null ? rs.getString("tech_name") : "");
            m.put("techPhone", rs.getString("tech_phone") != null ? rs.getString("tech_phone") : "");
            m.put("image", rs.getString("image_path") != null ? rs.getString("image_path") : "");
            m.put("rating", String.valueOf(userRating));
            m.put("feedback", rs.getString("user_feedback") != null ? rs.getString("user_feedback") : "");
            m.put("created", ccDateStr(rs.getTimestamp("created_at")));
            m.put("updated", ccDateTimeStr(rs.getTimestamp("updated_at")));
            issues.add(m);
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
    <title>Track Complaints — CampusCare</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/user-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Track Complaints"/>
            <jsp:param name="sectionLabel" value="Campus Portal"/>
        </jsp:include>

        <main class="cc-page-container">
            <div class="cc-page-head">
                <div>
                    <h1>Complaint Tracking &amp; History</h1>
                    <p>Monitor status timelines, technician assignments, resolution remarks, and feedback.</p>
                </div>
                <div class="cc-page-actions">
                    <a href="<%= ctx %>/report-issue.jsp" class="cc-btn cc-btn-primary">
                        <i class="fas fa-plus"></i> New Complaint
                    </a>
                </div>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <!-- Summary Bento Strip -->
            <div class="cc-kpi-row" style="margin-bottom:1.125rem;">
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Total Logged</span>
                        <span class="cc-kpi-icon navy"><i class="fas fa-folder-open"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= totalCount %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Open / Active</span>
                        <span class="cc-kpi-icon blue"><i class="fas fa-spinner"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= activeCount %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Resolved</span>
                        <span class="cc-kpi-icon green"><i class="fas fa-check-circle"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= resolvedCount %></div>
                </div>
                <div class="cc-kpi-card">
                    <div class="cc-kpi-top">
                        <span class="cc-kpi-label">Awaiting Rating</span>
                        <span class="cc-kpi-icon amber"><i class="fas fa-star"></i></span>
                    </div>
                    <div class="cc-kpi-val"><%= unratedCount %></div>
                </div>
            </div>

            <!-- Complaints Card -->
            <section class="cc-card">
                <div class="cc-card-header">
                    <div>
                        <div class="cc-card-title"><i class="fas fa-clipboard-list"></i> All Submitted Complaints</div>
                        <div class="cc-card-subtitle">Filter by status or category, or inspect any complaint timeline</div>
                    </div>
                </div>

                <% if (!issues.isEmpty()) { %>
                <div class="cc-toolbar">
                    <div class="cc-input-wrap cc-input-icon-left cc-search-box">
                        <i class="fas fa-search cc-input-prefix-icon"></i>
                        <input type="search" id="userIssueSearch" class="cc-input" placeholder="Search by ID, title, location, or technician...">
                    </div>
                    <select id="userStatusFilter" class="cc-select cc-filter-select" aria-label="Filter by status">
                        <option value="all">All Statuses</option>
                        <option value="Pending">Pending</option>
                        <option value="Assigned">Assigned</option>
                        <option value="In Progress">In Progress</option>
                        <option value="Resolved">Resolved</option>
                        <option value="Rejected">Rejected</option>
                    </select>
                    <select id="userCatFilter" class="cc-select cc-filter-select" aria-label="Filter by category">
                        <option value="all">All Categories</option>
                        <option value="IT & Network">IT &amp; Network</option>
                        <option value="Electrical">Electrical</option>
                        <option value="Plumbing">Plumbing</option>
                        <option value="Infrastructure">Infrastructure</option>
                        <option value="Cleanliness">Cleanliness</option>
                        <option value="Other">Other</option>
                    </select>
                    <button type="button" id="userFilterReset" class="cc-btn cc-btn-ghost cc-btn-sm">
                        <i class="fas fa-rotate-left"></i> Reset
                    </button>
                </div>
                <% } %>

                <% if (issues.isEmpty()) { %>
                    <div class="cc-empty">
                        <div class="cc-empty-icon"><i class="fas fa-inbox"></i></div>
                        <h3>No complaints submitted yet</h3>
                        <p>Submit your first campus issue report and monitor every update here.</p>
                        <a href="<%= ctx %>/report-issue.jsp" class="cc-btn cc-btn-primary">
                            <i class="fas fa-plus"></i> Submit First Request
                        </a>
                    </div>
                <% } else { %>
                    <!-- Desktop Table -->
                    <div class="cc-table-wrap cc-desktop-table-only">
                        <table class="cc-table">
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>Complaint &amp; Location</th>
                                    <th>Category</th>
                                    <th>Status</th>
                                    <th>Assigned Staff &amp; Response</th>
                                    <th>Submitted</th>
                                    <th style="text-align:right;">Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% for (Map<String, String> item : issues) {
                                    String searchBlob = item.get("ref") + " " + item.get("title") + " " + item.get("location") + " " + item.get("category") + " " + item.get("techName");
                                    int rVal = Integer.parseInt(item.get("rating"));
                                    String st = item.get("status");
                                %>
                                <tr class="user-issue-row"
                                    data-search="<%= ccEsc(searchBlob) %>"
                                    data-status="<%= ccEsc(st) %>"
                                    data-category="<%= ccEsc(item.get("category")) %>">
                                    <td><span class="cc-mono" style="font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %></span></td>
                                    <td>
                                        <span class="cc-issue-title"><%= ccEsc(item.get("title")) %></span>
                                        <span class="cc-issue-meta"><i class="fas fa-map-marker-alt"></i> <%= ccEsc(item.get("location")) %></span>
                                    </td>
                                    <td><span class="cc-tag"><%= ccEsc(item.get("category")) %></span></td>
                                    <td><span class="cc-badge <%= ccStatusClass(st) %>"><span class="cc-badge-dot"></span><%= ccEsc(st) %></span></td>
                                    <td style="max-width:260px;">
                                        <% if (!item.get("techName").isEmpty()) { %>
                                            <div style="font-size:0.8125rem;font-weight:600;color:var(--cc-navy);margin-bottom:0.2rem;">
                                                <i class="fas fa-hard-hat" style="color:var(--cc-blue);"></i> <%= ccEsc(item.get("techName")) %>
                                            </div>
                                        <% } %>
                                        <% if (!item.get("remark").isEmpty()) { %>
                                            <div style="font-size:0.78rem;color:var(--cc-text-secondary);display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden;">
                                                <%= ccEsc(item.get("remark")) %>
                                            </div>
                                        <% } else if (item.get("techName").isEmpty()) { %>
                                            <span style="font-size:0.78rem;color:var(--cc-text-muted);">Awaiting triage</span>
                                        <% } %>
                                    </td>
                                    <td class="cc-tabular" style="font-size:0.8125rem;color:var(--cc-text-secondary);"><%= ccEsc(item.get("created")) %></td>
                                    <td style="text-align:right;">
                                        <div style="display:inline-flex;gap:0.4rem;align-items:center;">
                                            <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm"
                                                onclick="openComplaintDetail(this)"
                                                data-id="<%= ccEsc(item.get("id")) %>"
                                                data-ref="<%= ccEsc(item.get("ref")) %>"
                                                data-title="<%= ccEsc(item.get("title")) %>"
                                                data-category="<%= ccEsc(item.get("category")) %>"
                                                data-location="<%= ccEsc(item.get("location")) %>"
                                                data-description="<%= ccEsc(item.get("description")) %>"
                                                data-status="<%= ccEsc(st) %>"
                                                data-remark="<%= ccEsc(item.get("remark")) %>"
                                                data-tech-name="<%= ccEsc(item.get("techName")) %>"
                                                data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                                data-image="<%= ccEsc(item.get("image")) %>"
                                                data-rating="<%= ccEsc(item.get("rating")) %>"
                                                data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                                data-created="<%= ccEsc(item.get("created")) %>"
                                                data-updated="<%= ccEsc(item.get("updated")) %>">
                                                <i class="fas fa-route"></i> Track
                                            </button>

                                            <% if (!item.get("image").isEmpty()) { %>
                                            <button type="button" class="cc-btn cc-btn-outline cc-btn-sm"
                                                onclick="openImageModal('<%= ctx %>/uploads/<%= ccEsc(item.get("image")) %>')" title="View attached photo">
                                                <i class="fas fa-image"></i>
                                            </button>
                                            <% } %>

                                            <% if ("Resolved".equals(st) && rVal == 0) { %>
                                            <button type="button" class="cc-btn cc-btn-primary cc-btn-sm" onclick="openRatingModal(<%= item.get("id") %>)">
                                                <i class="fas fa-star"></i> Rate
                                            </button>
                                            <% } else if ("Resolved".equals(st) && rVal > 0) { %>
                                            <span class="cc-tag cc-tag-green cc-tabular"><i class="fas fa-star"></i> <%= rVal %>/5</span>
                                            <% } %>

                                            <% if ("Pending".equals(st)) { %>
                                            <form id="deleteIssueForm_<%= item.get("id") %>" action="<%= ctx %>/DeleteIssueServlet" method="post" style="display:inline;">
                                                <jsp:include page="includes/csrf-field.jsp"/>
                                                <input type="hidden" name="issueId" value="<%= item.get("id") %>">
                                                <button type="button" class="cc-btn cc-btn-danger cc-btn-sm" onclick="openDeleteIssueModal(<%= item.get("id") %>, '<%= ccEsc(item.get("ref")) %>')" title="Withdraw complaint">
                                                    <i class="fas fa-trash-alt"></i>
                                                </button>
                                            </form>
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
                        <% for (Map<String, String> item : issues) {
                            int rVal = Integer.parseInt(item.get("rating"));
                            String st = item.get("status");
                        %>
                        <div class="cc-mobile-item user-issue-card">
                            <div class="cc-mobile-item-head">
                                <div>
                                    <span class="cc-mono" style="font-size:0.75rem;font-weight:700;color:var(--cc-text-secondary);"><%= ccEsc(item.get("ref")) %></span>
                                    <strong style="display:block;font-size:0.925rem;"><%= ccEsc(item.get("title")) %></strong>
                                </div>
                                <span class="cc-badge <%= ccStatusClass(st) %>"><span class="cc-badge-dot"></span><%= ccEsc(st) %></span>
                            </div>
                            <div class="cc-mobile-item-grid">
                                <div><strong style="color:var(--cc-text);">Category:</strong> <%= ccEsc(item.get("category")) %></div>
                                <div><strong style="color:var(--cc-text);">Date:</strong> <%= ccEsc(item.get("created")) %></div>
                                <div style="grid-column:span 2;"><strong style="color:var(--cc-text);">Location:</strong> <%= ccEsc(item.get("location")) %></div>
                            </div>
                            <div class="cc-mobile-item-actions">
                                <button type="button" class="cc-btn cc-btn-tonal cc-btn-sm" style="flex:1;"
                                    onclick="openComplaintDetail(this)"
                                    data-id="<%= ccEsc(item.get("id")) %>"
                                    data-ref="<%= ccEsc(item.get("ref")) %>"
                                    data-title="<%= ccEsc(item.get("title")) %>"
                                    data-category="<%= ccEsc(item.get("category")) %>"
                                    data-location="<%= ccEsc(item.get("location")) %>"
                                    data-description="<%= ccEsc(item.get("description")) %>"
                                    data-status="<%= ccEsc(st) %>"
                                    data-remark="<%= ccEsc(item.get("remark")) %>"
                                    data-tech-name="<%= ccEsc(item.get("techName")) %>"
                                    data-tech-phone="<%= ccEsc(item.get("techPhone")) %>"
                                    data-image="<%= ccEsc(item.get("image")) %>"
                                    data-rating="<%= ccEsc(item.get("rating")) %>"
                                    data-feedback="<%= ccEsc(item.get("feedback")) %>"
                                    data-created="<%= ccEsc(item.get("created")) %>"
                                    data-updated="<%= ccEsc(item.get("updated")) %>">
                                    <i class="fas fa-route"></i> Track
                                </button>
                                <% if ("Resolved".equals(st) && rVal == 0) { %>
                                <button type="button" class="cc-btn cc-btn-primary cc-btn-sm" onclick="openRatingModal(<%= item.get("id") %>)">
                                    <i class="fas fa-star"></i> Rate
                                </button>
                                <% } %>
                                <% if ("Pending".equals(st)) { %>
                                <button type="button" class="cc-btn cc-btn-danger cc-btn-sm" onclick="openDeleteIssueModal(<%= item.get("id") %>, '<%= ccEsc(item.get("ref")) %>')">
                                    <i class="fas fa-trash-alt"></i>
                                </button>
                                <% } %>
                            </div>
                        </div>
                        <% } %>
                    </div>

                    <div id="userEmptyFilter" class="cc-empty" style="display:none;">
                        <div class="cc-empty-icon"><i class="fas fa-filter-circle-xmark"></i></div>
                        <h3>No matching complaints</h3>
                        <p>Try clearing or changing your search and filter criteria.</p>
                    </div>

                    <div class="cc-pagination">
                        <span id="userPageInfo" class="cc-tabular"></span>
                        <div id="userPageBtns" class="cc-page-btns"></div>
                    </div>
                <% } %>
            </section>
        </main>
    </div>
</div>

<!-- Complaint Tracking & Detail Modal -->
<div class="cc-modal-backdrop" id="complaintDetailModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="complaintDetailTitle">
        <div class="cc-modal-header">
            <h3 id="complaintDetailTitle"><i class="fas fa-route"></i> <span>Complaint Tracking</span></h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('complaintDetailModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body" id="complaintDetailBody"></div>
    </div>
</div>

<!-- Photo Evidence Modal -->
<div class="cc-modal-backdrop" id="imageModal" aria-hidden="true">
    <div class="cc-modal cc-modal-lg" role="dialog" aria-modal="true" aria-labelledby="photoModalHeading">
        <div class="cc-modal-header">
            <h3 id="photoModalHeading"><i class="fas fa-image"></i> Attached Photo Evidence</h3>
            <button type="button" class="cc-modal-close" onclick="closeImageModal()" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <div style="text-align:center;background:var(--cc-surface-subtle);border:1px solid var(--cc-border);border-radius:var(--cc-radius-md);padding:1rem;">
                <img id="previewImage" src="" alt="Issue photo" style="max-height:420px;margin:0 auto;border-radius:var(--cc-radius-sm);" onerror="this.style.display='none'; document.getElementById('imageError').style.display='block';">
                <p id="imageError" style="display:none;color:var(--cc-danger-text);padding:2rem;">
                    <i class="fas fa-exclamation-triangle"></i> Unable to load photo attachment.
                </p>
            </div>
        </div>
    </div>
</div>

<!-- Rating Modal -->
<div class="cc-modal-backdrop" id="ratingModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="rateModalHeading">
        <div class="cc-modal-header">
            <h3 id="rateModalHeading"><i class="fas fa-star" style="color:var(--cc-warning);"></i> Rate Resolution</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('ratingModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <form action="<%= ctx %>/SubmitRatingServlet" method="post">
                <jsp:include page="includes/csrf-field.jsp"/>
                <input type="hidden" id="ratingIssueId" name="issueId">
                <div class="cc-field">
                    <label class="cc-label">Rating (1 to 5 Stars) <span class="cc-req">*</span></label>
                    <div class="cc-star-rating">
                        <input type="radio" id="star5" name="rating" value="5" required>
                        <label for="star5" title="5 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="star4" name="rating" value="4">
                        <label for="star4" title="4 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="star3" name="rating" value="3">
                        <label for="star3" title="3 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="star2" name="rating" value="2">
                        <label for="star2" title="2 stars"><i class="fas fa-star"></i></label>
                        <input type="radio" id="star1" name="rating" value="1">
                        <label for="star1" title="1 star"><i class="fas fa-star"></i></label>
                    </div>
                </div>
                <div class="cc-field">
                    <label for="ratingFeedback" class="cc-label">Feedback Comments <span class="cc-opt">(optional)</span></label>
                    <textarea id="ratingFeedback" name="feedback" class="cc-textarea" rows="3" placeholder="Tell us how the technician did..."></textarea>
                </div>
                <div class="cc-form-actions">
                    <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('ratingModal')">Cancel</button>
                    <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-check"></i> Submit Rating</button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- Delete Issue Confirmation Modal -->
<div class="cc-modal-backdrop" id="deleteIssueModal" aria-hidden="true">
    <div class="cc-modal" role="dialog" aria-modal="true" aria-labelledby="deleteModalHeading">
        <div class="cc-modal-header">
            <h3 id="deleteModalHeading"><i class="fas fa-triangle-exclamation" style="color:var(--cc-danger);"></i> Withdraw Complaint</h3>
            <button type="button" class="cc-modal-close" onclick="CampusCare.closeModal('deleteIssueModal')" aria-label="Close"><i class="fas fa-times"></i></button>
        </div>
        <div class="cc-modal-body">
            <p id="deleteConfirmText" style="font-size:0.9rem;color:var(--cc-text-secondary);">
                Are you sure you want to delete this pending complaint? This action cannot be undone.
            </p>
            <div class="cc-form-actions">
                <button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal('deleteIssueModal')">Cancel</button>
                <button type="button" class="cc-btn cc-btn-danger-solid" onclick="confirmDeleteIssue()">
                    <i class="fas fa-trash-alt"></i> Delete Complaint
                </button>
            </div>
        </div>
    </div>
</div>

<script>
var CTX = '<%= ctx %>';
var issueToDelete = null;

document.addEventListener('DOMContentLoaded', function() {
    var initialStatus = '<%= ccEsc(initialStatusFilter) %>';
    var statusSelect = document.getElementById('userStatusFilter');
    if (statusSelect && initialStatus && initialStatus !== 'all') {
        statusSelect.value = initialStatus;
    }

    if (document.querySelector('.user-issue-row')) {
        CampusCare.initDataView({
            rowSelector: '.user-issue-row',
            cardSelector: '.user-issue-card',
            searchId: 'userIssueSearch',
            filters: [
                { id: 'userStatusFilter', attr: 'status' },
                { id: 'userCatFilter', attr: 'category' }
            ],
            resetId: 'userFilterReset',
            emptyId: 'userEmptyFilter',
            infoId: 'userPageInfo',
            pageBtnsId: 'userPageBtns',
            pageSize: 8
        });
    }
});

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

function openRatingModal(issueId) {
    document.getElementById('ratingIssueId').value = issueId;
    CampusCare.openModal('ratingModal');
}

function openDeleteIssueModal(id, ref) {
    issueToDelete = id;
    document.getElementById('deleteConfirmText').textContent =
        'Are you sure you want to delete complaint ' + (ref || '') + '? This action cannot be undone.';
    CampusCare.openModal('deleteIssueModal');
}
function confirmDeleteIssue() {
    if (issueToDelete) {
        document.getElementById('deleteIssueForm_' + issueToDelete).submit();
    }
}

function openComplaintDetail(btn) {
    var d = btn.dataset;
    var esc = CampusCare.escapeHtml;
    var titleEl = document.querySelector('#complaintDetailTitle span');
    if (titleEl) titleEl.textContent = d.ref + ' — ' + d.title;

    var techDisplay = d.techName
        ? esc(d.techName) + (d.techPhone ? ' &bull; <a href="tel:' + esc(d.techPhone) + '">' + esc(d.techPhone) + '</a>' : '')
        : '<span style="color:var(--cc-text-muted);font-weight:400;">Not assigned yet</span>';

    var imgHtml = d.image
        ? '<div style="margin-top:1rem;"><span class="cc-label">Photo Attachment</span>' +
          '<img src="' + CTX + '/uploads/' + encodeURIComponent(d.image) + '" alt="Evidence photo" style="max-height:260px;border-radius:10px;border:1px solid var(--cc-border);"></div>'
        : '';

    var remarkHtml = d.remark
        ? '<div class="cc-remark-box" style="margin-top:1rem;"><strong style="display:block;font-size:0.725rem;text-transform:uppercase;margin-bottom:0.25rem;">Resolution / Admin Remark</strong>' + esc(d.remark) + '</div>'
        : '';

    var ratingNum = Number(d.rating || 0);
    var ratingHtml = '';
    if (d.status === 'Resolved') {
        if (ratingNum > 0) {
            ratingHtml = '<div class="cc-detail-box" style="margin-top:1rem;"><span>Your Rating &amp; Feedback</span>' +
                '<strong>' + esc(d.rating) + ' / 5 Stars</strong>' +
                (d.feedback ? '<p style="font-size:0.8125rem;color:var(--cc-text-secondary);margin-top:0.25rem;">' + esc(d.feedback) + '</p>' : '') +
                '</div>';
        } else {
            ratingHtml = '<div class="cc-alert cc-alert-warning" style="margin-top:1rem;margin-bottom:0;">' +
                '<i class="fas fa-star"></i><div><strong>Service feedback pending</strong><p style="font-size:0.8rem;margin:0.2rem 0 0.5rem;">Let the administration know how the repair went.</p>' +
                '<button type="button" class="cc-btn cc-btn-primary cc-btn-sm" onclick="CampusCare.closeModal(\'complaintDetailModal\');openRatingModal(' + Number(d.id) + ')">Rate Resolution</button></div></div>';
        }
    }

    document.getElementById('complaintDetailBody').innerHTML =
        '<div style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:0.5rem;margin-bottom:1rem;">' +
            CampusCare.statusBadgeHtml(d.status) +
            '<span class="cc-tag">' + esc(d.category) + '</span>' +
        '</div>' +
        '<div class="cc-detail-grid" style="margin-bottom:1rem;">' +
            '<div class="cc-detail-box"><span>Location</span><strong>' + esc(d.location) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Assigned Technician</span><strong>' + techDisplay + '</strong></div>' +
            '<div class="cc-detail-box"><span>Submitted</span><strong>' + esc(d.created) + '</strong></div>' +
            '<div class="cc-detail-box"><span>Last Updated</span><strong>' + esc(d.updated) + '</strong></div>' +
        '</div>' +
        '<div class="cc-detail-box" style="margin-bottom:1rem;"><span>Description</span><strong>' +
            (d.description ? esc(d.description) : '<em style="color:var(--cc-text-muted);font-weight:400;">No additional description provided.</em>') +
        '</strong></div>' +
        '<span class="cc-label">Progress Timeline</span>' +
        CampusCare.buildTimelineHtml(d) +
        remarkHtml + imgHtml + ratingHtml +
        '<div class="cc-form-actions">' +
            '<button type="button" class="cc-btn cc-btn-outline" onclick="CampusCare.closeModal(\'complaintDetailModal\')">Close</button>' +
        '</div>';

    CampusCare.openModal('complaintDetailModal');
}
</script>
</body>
</html>
