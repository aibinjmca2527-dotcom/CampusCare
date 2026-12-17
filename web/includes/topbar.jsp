<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="helpers.jspf" %>
<%
    String tbCtx = request.getContextPath();
    String tbTitle = request.getParameter("pageTitle");
    if (tbTitle == null || tbTitle.trim().isEmpty()) tbTitle = "Workspace";
    String tbSection = request.getParameter("sectionLabel");
    if (tbSection == null || tbSection.trim().isEmpty()) tbSection = "CampusCare";

    String tbRole = String.valueOf(session.getAttribute("userRole"));
    boolean tbIsAdmin = "admin".equals(tbRole);
    String tbName = String.valueOf(session.getAttribute("userName"));
    String tbImg = (String) session.getAttribute("profileImage");
    String tbInitial = (tbName == null || tbName.isEmpty() || "null".equals(tbName))
            ? (tbIsAdmin ? "A" : "U") : tbName.substring(0, 1).toUpperCase();

    List<String[]> tbNotifs = new ArrayList<>();
    Object tbUidObj = session.getAttribute("userId");
    if (tbUidObj instanceof Integer) {
        int tbUid = (Integer) tbUidObj;
        try (Connection tbConn = DBConnection.getConnection()) {
            if (tbIsAdmin) {
                PreparedStatement tpst = tbConn.prepareStatement(
                    "SELECT i.id, i.title, i.status, i.category, i.user_rating, u.full_name, i.updated_at " +
                    "FROM issues i JOIN users u ON i.user_id = u.id " +
                    "WHERE i.status = 'Pending' OR i.user_rating IS NOT NULL " +
                    "ORDER BY i.updated_at DESC LIMIT 6");
                ResultSet trs = tpst.executeQuery();
                while (trs.next()) {
                    int iid = trs.getInt("id");
                    String st = trs.getString("status");
                    int ur = trs.getInt("user_rating");
                    String ttl = trs.getString("title");
                    String rep = trs.getString("full_name");
                    if ("Pending".equals(st)) {
                        tbNotifs.add(new String[]{
                            "fa-clock", "#E9A23B",
                            "#" + String.format("%04d", iid) + " Pending Review",
                            ttl + " (" + rep + ")",
                            tbCtx + "/admin-dashboard.jsp"
                        });
                    } else if (ur > 0) {
                        tbNotifs.add(new String[]{
                            "fa-star", "#16A36A",
                            "Rated " + ur + "/5 by " + rep,
                            "#" + String.format("%04d", iid) + " " + ttl,
                            tbCtx + "/admin-dashboard.jsp"
                        });
                    }
                }
            } else {
                PreparedStatement tpst = tbConn.prepareStatement(
                    "SELECT i.id, i.title, i.status, i.user_rating, t.name as tech_name, i.updated_at " +
                    "FROM issues i LEFT JOIN technicians t ON i.assigned_technician_id = t.id " +
                    "WHERE i.user_id = ? ORDER BY i.updated_at DESC LIMIT 6");
                tpst.setInt(1, tbUid);
                ResultSet trs = tpst.executeQuery();
                while (trs.next()) {
                    int iid = trs.getInt("id");
                    String st = trs.getString("status");
                    String ttl = trs.getString("title");
                    String tn = trs.getString("tech_name");
                    int ur = trs.getInt("user_rating");
                    if ("Resolved".equals(st) && ur == 0) {
                        tbNotifs.add(new String[]{
                            "fa-star", "#E9A23B",
                            "Feedback requested on #" + String.format("%04d", iid),
                            ttl + " is resolved — rate the service",
                            tbCtx + "/my-complaints.jsp"
                        });
                    } else if ("In Progress".equals(st) || "Assigned".equals(st)) {
                        tbNotifs.add(new String[]{
                            "fa-wrench", "#2878B5",
                            "#" + String.format("%04d", iid) + " " + st,
                            ttl + (tn != null ? " • Tech: " + tn : ""),
                            tbCtx + "/my-complaints.jsp"
                        });
                    } else if ("Rejected".equals(st)) {
                        tbNotifs.add(new String[]{
                            "fa-circle-xmark", "#DC4545",
                            "#" + String.format("%04d", iid) + " Rejected",
                            ttl + " — check admin remarks",
                            tbCtx + "/my-complaints.jsp"
                        });
                    } else if ("Pending".equals(st)) {
                        tbNotifs.add(new String[]{
                            "fa-hourglass-half", "#E9A23B",
                            "#" + String.format("%04d", iid) + " Queued",
                            ttl + " is awaiting assignment",
                            tbCtx + "/my-complaints.jsp"
                        });
                    }
                }
            }
        } catch (Exception ignored) {}
    }
%>
<header class="cc-topbar">
    <div class="cc-topbar-left">
        <button type="button" class="cc-btn cc-btn-ghost cc-btn-icon cc-sidebar-toggle-desktop" id="ccDesktopSidebarBtn" aria-label="Toggle sidebar">
            <i class="fas fa-bars"></i>
        </button>
        <button type="button" class="cc-btn cc-btn-ghost cc-btn-icon cc-sidebar-toggle-mobile" id="ccMobileMenuBtn" aria-label="Open navigation menu">
            <i class="fas fa-bars"></i>
        </button>
        <div class="cc-breadcrumb">
            <div class="cc-breadcrumb-trail">
                <span><%= ccEsc(tbSection) %></span>
                <i class="fas fa-chevron-right" style="font-size:0.6rem;"></i>
                <span><%= ccEsc(tbTitle) %></span>
            </div>
            <div class="cc-breadcrumb-title"><%= ccEsc(tbTitle) %></div>
        </div>
    </div>

    <div class="cc-topbar-right">
        <% if (!tbIsAdmin) { %>
            <a href="<%= tbCtx %>/report-issue.jsp" class="cc-btn cc-btn-primary cc-btn-sm cc-no-print">
                <i class="fas fa-plus"></i>
                <span class="cc-public-nav-hide-sm">Report Issue</span>
            </a>
        <% } %>

        <!-- Notifications Popover -->
        <div class="cc-dropdown-wrap cc-no-print">
            <button type="button" class="cc-btn cc-btn-icon cc-notif-btn" data-popover-target="ccNotifPopover" aria-label="Notifications">
                <i class="fas fa-bell"></i>
                <% if (!tbNotifs.isEmpty()) { %>
                    <span class="cc-notif-dot cc-tabular"><%= tbNotifs.size() %></span>
                <% } %>
            </button>
            <div class="cc-popover" id="ccNotifPopover" role="region" aria-label="Notifications">
                <div class="cc-popover-header">
                    <span>Notifications</span>
                    <span class="cc-tag cc-tabular"><%= tbNotifs.size() %> updates</span>
                </div>
                <div class="cc-popover-list">
                    <% if (tbNotifs.isEmpty()) { %>
                        <div style="padding:1.5rem 1rem;text-align:center;color:var(--cc-text-secondary);font-size:0.8125rem;">
                            <i class="fas fa-check-circle" style="color:var(--cc-success);font-size:1.25rem;margin-bottom:0.4rem;display:block;"></i>
                            You are all caught up.
                        </div>
                    <% } else {
                        for (String[] n : tbNotifs) { %>
                        <a href="<%= n[4] %>" class="cc-popover-item">
                            <i class="fas <%= n[0] %>" style="color:<%= n[1] %>;"></i>
                            <div>
                                <strong style="display:block;font-size:0.8rem;color:var(--cc-text);"><%= ccEsc(n[2]) %></strong>
                                <span style="font-size:0.75rem;color:var(--cc-text-secondary);"><%= ccEsc(n[3]) %></span>
                            </div>
                        </a>
                    <%  }
                       } %>
                </div>
            </div>
        </div>

        <!-- User Profile Menu -->
        <div class="cc-dropdown-wrap cc-no-print">
            <button type="button" class="cc-profile-pill" data-popover-target="ccProfilePopover" aria-label="Account menu">
                <% if (tbImg != null && !tbImg.trim().isEmpty()) { %>
                    <img src="<%= tbCtx %>/uploads/<%= ccEsc(tbImg) %>" alt="<%= ccEsc(tbName) %>" class="cc-avatar-img">
                <% } else { %>
                    <span class="cc-avatar"><%= ccEsc(tbInitial) %></span>
                <% } %>
                <span class="cc-profile-pill-name"><%= ccEsc(tbName) %></span>
                <i class="fas fa-chevron-down cc-profile-pill-caret" style="font-size:0.65rem;color:var(--cc-text-muted);"></i>
            </button>
            <div class="cc-popover cc-popover-sm" id="ccProfilePopover">
                <div style="padding:0.75rem 1rem;border-bottom:1px solid var(--cc-border);">
                    <strong style="display:block;font-size:0.8125rem;"><%= ccEsc(tbName) %></strong>
                    <span style="font-size:0.725rem;color:var(--cc-text-secondary);"><%= tbIsAdmin ? "Administrator" : "Campus Member" %></span>
                </div>
                <a href="<%= tbCtx %>/<%= tbIsAdmin ? "admin-profile.jsp" : "profile.jsp" %>" class="cc-popover-menu-link">
                    <i class="fas fa-user-cog"></i> Profile Settings
                </a>
                <a href="<%= tbCtx %>/index.jsp" class="cc-popover-menu-link">
                    <i class="fas fa-globe"></i> Campus Portal
                </a>
                <a href="<%= tbCtx %>/LogoutServlet" class="cc-popover-menu-link danger">
                    <i class="fas fa-sign-out-alt"></i> Sign Out
                </a>
            </div>
        </div>
    </div>
</header>
