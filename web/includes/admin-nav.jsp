<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="helpers.jspf" %>
<%
    String navCtx = request.getContextPath();
    String navUri = request.getRequestURI();
    String navUserName = String.valueOf(session.getAttribute("userName"));
    String navAdminProfileImage = (String) session.getAttribute("profileImage");
    String navInitial = (navUserName == null || navUserName.isEmpty() || "null".equals(navUserName))
            ? "A" : navUserName.substring(0, 1).toUpperCase();

    int navPendingCount = 0;
    try (Connection navConn = DBConnection.getConnection()) {
        ResultSet nrs = navConn.createStatement().executeQuery("SELECT COUNT(*) FROM issues WHERE status = 'Pending'");
        if (nrs.next()) navPendingCount = nrs.getInt(1);
    } catch (Exception ignored) {}

    boolean issuesActive  = navUri != null && navUri.endsWith("admin-dashboard.jsp");
    boolean techActive    = navUri != null && navUri.endsWith("admin-technicians.jsp");
    boolean usersActive   = navUri != null && navUri.endsWith("admin-users.jsp");
    boolean profileActive = navUri != null && navUri.endsWith("admin-profile.jsp");
%>
<div class="cc-sidebar-backdrop" id="ccSidebarBackdrop"></div>

<aside class="cc-sidebar" id="ccSidebar" aria-label="Administrator Navigation">
    <a href="<%= navCtx %>/admin-dashboard.jsp" class="cc-sidebar-brand">
        <span class="cc-brand-mark"><i class="fas fa-shield-halved"></i></span>
        <span class="cc-brand-text">
            <strong>CampusCare</strong>
            <span>Admin Operations</span>
        </span>
    </a>

    <nav class="cc-sidebar-nav">
        <div class="cc-nav-section">Operations</div>
        <a href="<%= navCtx %>/admin-dashboard.jsp" class="cc-nav-item<%= issuesActive ? " active" : "" %>" title="Command Center">
            <i class="fas fa-chart-line"></i>
            <span class="cc-nav-label">Command Center</span>
            <% if (navPendingCount > 0) { %>
                <span class="cc-nav-badge cc-tabular"><%= navPendingCount %></span>
            <% } %>
        </a>
        <a href="<%= navCtx %>/admin-technicians.jsp" class="cc-nav-item<%= techActive ? " active" : "" %>" title="Maintenance Staff">
            <i class="fas fa-hard-hat"></i>
            <span class="cc-nav-label">Maintenance Staff</span>
        </a>
        <a href="<%= navCtx %>/admin-users.jsp" class="cc-nav-item<%= usersActive ? " active" : "" %>" title="Users &amp; Governance">
            <i class="fas fa-users-cog"></i>
            <span class="cc-nav-label">Users &amp; Access</span>
        </a>

        <div class="cc-nav-section">Account</div>
        <a href="<%= navCtx %>/admin-profile.jsp" class="cc-nav-item<%= profileActive ? " active" : "" %>" title="Admin Profile">
            <i class="fas fa-user-shield"></i>
            <span class="cc-nav-label">Admin Profile</span>
        </a>
        <a href="<%= navCtx %>/index.jsp" class="cc-nav-item" title="Public Overview">
            <i class="fas fa-globe"></i>
            <span class="cc-nav-label">Public Portal</span>
        </a>
    </nav>

    <div class="cc-sidebar-footer">
        <a href="<%= navCtx %>/admin-profile.jsp" class="cc-sidebar-user" title="Edit Admin Profile">
            <% if (navAdminProfileImage != null && !navAdminProfileImage.trim().isEmpty()) { %>
                <img src="<%= navCtx %>/uploads/<%= ccEsc(navAdminProfileImage) %>" alt="<%= ccEsc(navUserName) %>" class="cc-avatar-img">
            <% } else { %>
                <span class="cc-avatar"><%= ccEsc(navInitial) %></span>
            <% } %>
            <div class="cc-sidebar-user-meta">
                <strong><%= ccEsc(navUserName) %></strong>
                <span>Administrator</span>
            </div>
        </a>
        <a href="<%= navCtx %>/LogoutServlet" class="cc-nav-item cc-nav-logout" title="Sign Out">
            <i class="fas fa-sign-out-alt"></i>
            <span class="cc-nav-label">Sign Out</span>
        </a>
    </div>
</aside>
