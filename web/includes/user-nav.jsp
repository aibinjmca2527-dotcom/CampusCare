<%@ page pageEncoding="UTF-8" %>
<%@ page import="java.sql.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="helpers.jspf" %>
<%
    String navCtx = request.getContextPath();
    String navUri = request.getRequestURI();
    String navUserName = String.valueOf(session.getAttribute("userName"));
    String navProfileImage = (String) session.getAttribute("profileImage");
    String navInitial = (navUserName == null || navUserName.isEmpty() || "null".equals(navUserName))
            ? "U" : navUserName.substring(0, 1).toUpperCase();

    String navDepartment = "";
    int navActiveCount = 0;
    Object navUidObj = session.getAttribute("userId");
    if (navUidObj instanceof Integer) {
        int navUid = (Integer) navUidObj;
        try (Connection navConn = DBConnection.getConnection()) {
            PreparedStatement npst = navConn.prepareStatement("SELECT department FROM users WHERE id = ?");
            npst.setInt(1, navUid);
            ResultSet nrs = npst.executeQuery();
            if (nrs.next() && nrs.getString("department") != null) {
                navDepartment = nrs.getString("department");
            }
            PreparedStatement npst2 = navConn.prepareStatement(
                "SELECT COUNT(*) FROM issues WHERE user_id = ? AND status IN ('Pending','Assigned','In Progress')");
            npst2.setInt(1, navUid);
            ResultSet nrs2 = npst2.executeQuery();
            if (nrs2.next()) navActiveCount = nrs2.getInt(1);
        } catch (Exception ignored) {}
    }

    String navRoleLabel = "Student";
    if ("Faculty".equalsIgnoreCase(navDepartment)) navRoleLabel = "Faculty";
    else if ("Staff".equalsIgnoreCase(navDepartment)) navRoleLabel = "Campus Staff";
    else if (!navDepartment.isEmpty()) navRoleLabel = "Student • " + navDepartment;

    boolean overviewActive = navUri != null && navUri.endsWith("user-dashboard.jsp");
    boolean reportActive   = navUri != null && navUri.endsWith("report-issue.jsp");
    boolean historyActive  = navUri != null && navUri.endsWith("my-complaints.jsp");
    boolean profileActive  = navUri != null && navUri.endsWith("profile.jsp");
%>
<div class="cc-sidebar-backdrop" id="ccSidebarBackdrop"></div>

<aside class="cc-sidebar" id="ccSidebar" aria-label="Primary Navigation">
    <a href="<%= navCtx %>/user-dashboard.jsp" class="cc-sidebar-brand">
        <span class="cc-brand-mark"><i class="fas fa-university"></i></span>
        <span class="cc-brand-text">
            <strong>CampusCare</strong>
            <span><%= "Faculty".equalsIgnoreCase(navDepartment) ? "Faculty Portal" : ("Staff".equalsIgnoreCase(navDepartment) ? "Staff Portal" : "Student Portal") %></span>
        </span>
    </a>

    <nav class="cc-sidebar-nav">
        <div class="cc-nav-section">Workspace</div>
        <a href="<%= navCtx %>/user-dashboard.jsp" class="cc-nav-item<%= overviewActive ? " active" : "" %>" title="Dashboard">
            <i class="fas fa-th-large"></i>
            <span class="cc-nav-label">Dashboard</span>
        </a>
        <a href="<%= navCtx %>/report-issue.jsp" class="cc-nav-item<%= reportActive ? " active" : "" %>" title="Report New Issue">
            <i class="fas fa-plus-circle"></i>
            <span class="cc-nav-label">Report Issue</span>
        </a>
        <a href="<%= navCtx %>/my-complaints.jsp" class="cc-nav-item<%= historyActive ? " active" : "" %>" title="Track Complaints">
            <i class="fas fa-clipboard-list"></i>
            <span class="cc-nav-label">Track Complaints</span>
            <% if (navActiveCount > 0) { %>
                <span class="cc-nav-badge cc-tabular"><%= navActiveCount %></span>
            <% } %>
        </a>

        <div class="cc-nav-section">Account</div>
        <a href="<%= navCtx %>/profile.jsp" class="cc-nav-item<%= profileActive ? " active" : "" %>" title="Profile Settings">
            <i class="fas fa-user-cog"></i>
            <span class="cc-nav-label">Profile Settings</span>
        </a>
        <a href="<%= navCtx %>/index.jsp" class="cc-nav-item" title="Campus Overview">
            <i class="fas fa-globe"></i>
            <span class="cc-nav-label">Public Portal</span>
        </a>
    </nav>

    <div class="cc-sidebar-footer">
        <a href="<%= navCtx %>/profile.jsp" class="cc-sidebar-user" title="View Profile">
            <% if (navProfileImage != null && !navProfileImage.trim().isEmpty()) { %>
                <img src="<%= navCtx %>/uploads/<%= ccEsc(navProfileImage) %>" alt="<%= ccEsc(navUserName) %>" class="cc-avatar-img">
            <% } else { %>
                <span class="cc-avatar"><%= ccEsc(navInitial) %></span>
            <% } %>
            <div class="cc-sidebar-user-meta">
                <strong><%= ccEsc(navUserName) %></strong>
                <span><%= ccEsc(navRoleLabel) %></span>
            </div>
        </a>
        <a href="<%= navCtx %>/LogoutServlet" class="cc-nav-item cc-nav-logout" title="Sign Out">
            <i class="fas fa-sign-out-alt"></i>
            <span class="cc-nav-label">Sign Out</span>
        </a>
    </div>
</aside>
