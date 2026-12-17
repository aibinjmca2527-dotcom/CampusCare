<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%@ page import="java.sql.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="includes/helpers.jspf" %>
<%
    if (session.getAttribute("userId") == null || !"admin".equals(session.getAttribute("userRole"))) {
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    int userId = (Integer) session.getAttribute("userId");
    String fullName = "", email = "", joinedDate = "—";
    String profileImage = (String) session.getAttribute("profileImage");
    int totalCampusIssues = 0, totalTechs = 0;

    try (Connection conn = DBConnection.getConnection()) {
        PreparedStatement pst = conn.prepareStatement(
            "SELECT full_name, email, profile_image, created_at FROM users WHERE id = ?");
        pst.setInt(1, userId);
        ResultSet rs = pst.executeQuery();
        if (rs.next()) {
            fullName = rs.getString("full_name");
            email    = rs.getString("email");
            joinedDate = ccDateStr(rs.getTimestamp("created_at"));
            if (profileImage == null) profileImage = rs.getString("profile_image");
        }

        Statement st = conn.createStatement();
        ResultSet rsI = st.executeQuery("SELECT COUNT(*) FROM issues");
        if (rsI.next()) totalCampusIssues = rsI.getInt(1);
        ResultSet rsT = st.executeQuery("SELECT COUNT(*) FROM technicians");
        if (rsT.next()) totalTechs = rsT.getInt(1);
    } catch (Exception e) { e.printStackTrace(); }

    String initial = fullName.isEmpty() ? "A" : fullName.substring(0, 1).toUpperCase();
    String ctx = request.getContextPath();
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Admin Profile — CampusCare</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/admin-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Admin Profile"/>
            <jsp:param name="sectionLabel" value="Account"/>
        </jsp:include>

        <main class="cc-page-container cc-page-narrow">
            <div class="cc-page-head">
                <div>
                    <h1>Administrator Profile</h1>
                    <p>Manage your display name, profile avatar, and administrator password</p>
                </div>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <div class="cc-bento">
                <!-- Identity Bento Card (4 cols) -->
                <section class="cc-card cc-span-4">
                    <div class="cc-card-body" style="text-align:center;">
                        <div class="cc-profile-avatar-wrap" id="avatarClickTarget" style="margin:0 auto 1rem;" title="Click to upload photo">
                            <% if (profileImage != null && !profileImage.trim().isEmpty()) { %>
                                <img src="<%= ctx %>/uploads/<%= ccEsc(profileImage) %>" alt="<%= ccEsc(fullName) %>" class="cc-avatar-img">
                            <% } else { %>
                                <div class="cc-avatar"><%= ccEsc(initial) %></div>
                            <% } %>
                            <div class="cc-profile-avatar-overlay"><i class="fas fa-camera"></i></div>
                        </div>
                        <h2 style="font-size:1.1rem;margin-bottom:0.25rem;"><%= ccEsc(fullName) %></h2>
                        <p style="font-size:0.8125rem;color:var(--cc-text-secondary);margin-bottom:0.75rem;"><%= ccEsc(email) %></p>
                        <span class="cc-tag cc-tag-navy"><i class="fas fa-shield-halved"></i> System Administrator</span>

                        <div class="cc-detail-grid" style="margin-top:1.35rem;text-align:left;">
                            <div class="cc-detail-box">
                                <span>Campus Tickets</span>
                                <strong class="cc-tabular"><%= totalCampusIssues %></strong>
                            </div>
                            <div class="cc-detail-box">
                                <span>Tech Roster</span>
                                <strong class="cc-tabular"><%= totalTechs %></strong>
                            </div>
                            <div class="cc-detail-box" style="grid-column:span 2;">
                                <span>Admin Since</span>
                                <strong class="cc-tabular"><%= ccEsc(joinedDate) %></strong>
                            </div>
                        </div>
                    </div>
                </section>

                <!-- Edit Form Bento Card (8 cols) -->
                <section class="cc-card cc-span-8">
                    <div class="cc-card-header">
                        <div class="cc-card-title"><i class="fas fa-user-shield"></i> Account &amp; Security Settings</div>
                    </div>
                    <div class="cc-card-body">
                        <form action="<%= ctx %>/UpdateProfileServlet" method="post" enctype="multipart/form-data" id="adminProfileForm">
                            <jsp:include page="includes/csrf-field.jsp"/>
                            <div class="cc-field">
                                <label for="profilePhotoInput" class="cc-label">Profile Photo <span class="cc-opt">(JPG or PNG, max 5MB)</span></label>
                                <input type="file" name="profilePhoto" id="profilePhotoInput" class="cc-input" accept="image/jpeg,image/png,image/jpg" style="padding:0.45rem 0.75rem;">
                            </div>

                            <div class="cc-field">
                                <label for="adminFullName" class="cc-label">Full Name <span class="cc-req">*</span></label>
                                <input type="text" name="fullName" id="adminFullName" class="cc-input" value="<%= ccEsc(fullName) %>" required>
                            </div>

                            <div class="cc-field">
                                <label for="adminEmail" class="cc-label">Administrator Email <span class="cc-opt">(read-only)</span></label>
                                <input type="email" id="adminEmail" class="cc-input" value="<%= ccEsc(email) %>" disabled>
                            </div>

                            <hr class="cc-divider">
                            <h3 style="font-size:0.95rem;margin-bottom:0.875rem;display:flex;align-items:center;gap:0.5rem;">
                                <i class="fas fa-lock" style="color:var(--cc-blue);"></i> Change Password
                                <span style="font-size:0.775rem;font-weight:400;color:var(--cc-text-secondary);">(leave blank to keep current)</span>
                            </h3>

                            <div class="cc-form-grid">
                                <div class="cc-field">
                                    <label for="newPassword" class="cc-label">New Password</label>
                                    <div class="cc-input-wrap">
                                        <input type="password" name="newPassword" id="newPassword" class="cc-input"
                                            placeholder="Min 6 chars, 1 uppercase, 1 digit"
                                            minlength="6"
                                            pattern="(?=.*[A-Z])(?=.*\d).{6,}"
                                            title="At least 6 characters, one uppercase letter, and one digit"
                                            oninput="CampusCare.checkPasswordStrength(this, 'pwHint'); checkPwMatch();">
                                        <button type="button" class="cc-pw-toggle" onclick="CampusCare.togglePassword('newPassword', this)" aria-label="Show password">
                                            <i class="fas fa-eye"></i>
                                        </button>
                                    </div>
                                    <div id="pwHint"></div>
                                </div>
                                <div class="cc-field">
                                    <label for="confirmPassword" class="cc-label">Confirm Password</label>
                                    <div class="cc-input-wrap">
                                        <input type="password" name="confirmPassword" id="confirmPassword" class="cc-input"
                                            placeholder="Repeat new password" minlength="6" oninput="checkPwMatch()">
                                        <button type="button" class="cc-pw-toggle" onclick="CampusCare.togglePassword('confirmPassword', this)" aria-label="Show password">
                                            <i class="fas fa-eye"></i>
                                        </button>
                                    </div>
                                    <span id="pwMatchError" class="cc-field-error">Passwords do not match.</span>
                                </div>
                            </div>

                            <div class="cc-form-actions">
                                <a href="<%= ctx %>/admin-dashboard.jsp" class="cc-btn cc-btn-outline">Cancel</a>
                                <button type="submit" class="cc-btn cc-btn-primary"><i class="fas fa-save"></i> Save Changes</button>
                            </div>
                        </form>
                    </div>
                </section>
            </div>
        </main>
    </div>
</div>

<script>
document.getElementById('avatarClickTarget').addEventListener('click', function() {
    document.getElementById('profilePhotoInput').click();
});

document.getElementById('profilePhotoInput').addEventListener('change', function() {
    var file = this.files[0];
    if (!file) return;
    var reader = new FileReader();
    reader.onload = function(e) {
        var wrap = document.getElementById('avatarClickTarget');
        var existing = wrap.querySelector('img, .cc-avatar');
        if (existing) existing.remove();
        var img = document.createElement('img');
        img.src = e.target.result;
        img.alt = 'Profile preview';
        img.className = 'cc-avatar-img';
        wrap.insertBefore(img, wrap.querySelector('.cc-profile-avatar-overlay'));
    };
    reader.readAsDataURL(file);
});

function checkPwMatch() {
    var np = document.getElementById('newPassword').value;
    var cp = document.getElementById('confirmPassword').value;
    var err = document.getElementById('pwMatchError');
    if (np && cp && np !== cp) {
        err.classList.add('visible');
        document.getElementById('confirmPassword').classList.add('is-invalid');
        return false;
    }
    err.classList.remove('visible');
    document.getElementById('confirmPassword').classList.remove('is-invalid');
    return true;
}

document.getElementById('adminProfileForm').addEventListener('submit', function(e) {
    if (!checkPwMatch()) {
        e.preventDefault();
        CampusCare.toast('New passwords do not match.', 'error');
    }
});
</script>
</body>
</html>
