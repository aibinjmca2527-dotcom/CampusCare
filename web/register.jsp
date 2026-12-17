<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%
    if (session.getAttribute("justRegistered") != null) {
        session.removeAttribute("justRegistered");
        response.sendRedirect(request.getContextPath() + "/login.jsp");
        return;
    }
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Create Account — CampusCare</title>
</head>
<body>
<script>
window.onpageshow = function(event) {
    if (event.persisted) window.location.reload();
};
</script>

<div class="cc-auth-shell">
    <aside class="cc-auth-aside">
        <div>
            <a href="<%= ctx %>/index.jsp" style="display:inline-flex;align-items:center;gap:0.75rem;color:#FFFFFF;text-decoration:none;margin-bottom:2.5rem;">
                <span class="cc-brand-mark" style="background:rgba(255,255,255,0.16);border:1px solid rgba(255,255,255,0.2);">
                    <i class="fas fa-university"></i>
                </span>
                <span class="cc-brand-text">
                    <strong style="color:#FFFFFF;">CampusCare</strong>
                    <span style="color:rgba(255,255,255,0.72);">Student &amp; Faculty Onboarding</span>
                </span>
            </a>
            <h2>Create your campus reporting account</h2>
            <p>Students, faculty, and campus staff can register in seconds to report facility defects and receive live repair updates.</p>

            <div class="cc-auth-feature-list">
                <div class="cc-auth-feature">
                    <i class="fas fa-building-user"></i>
                    <div>
                        <strong>Department Tagging</strong>
                        <span>Select your academic department or faculty/staff role so admins route tickets efficiently.</span>
                    </div>
                </div>
                <div class="cc-auth-feature">
                    <i class="fas fa-star"></i>
                    <div>
                        <strong>Service Quality Feedback</strong>
                        <span>Rate completed repairs to maintain high campus maintenance standards.</span>
                    </div>
                </div>
            </div>
        </div>
        <div style="font-size:0.775rem;color:rgba(255,255,255,0.65);">
            Already have an account? Sign in from the portal card.
        </div>
    </aside>

    <main class="cc-auth-main">
        <div style="width:100%;max-width:520px;margin-bottom:1.25rem;display:flex;align-items:center;justify-content:space-between;">
            <a href="<%= ctx %>/index.jsp" class="cc-btn cc-btn-ghost cc-btn-sm">
                <i class="fas fa-arrow-left"></i> Back to Portal
            </a>
            <span class="cc-tag cc-tag-blue"><i class="fas fa-user-plus"></i> Registration</span>
        </div>

        <div class="cc-auth-card wide">
            <div style="margin-bottom:1.35rem;">
                <h1 style="font-size:1.375rem;font-weight:700;margin-bottom:0.35rem;">Create Account</h1>
                <p style="font-size:0.875rem;color:var(--cc-text-secondary);">Register as a student, faculty member, or staff member.</p>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <form action="<%= ctx %>/RegisterServlet" method="post" id="registerForm">
                <div class="cc-field">
                    <label for="regName" class="cc-label">Full Name <span class="cc-req">*</span></label>
                    <input type="text" name="fullName" id="regName" class="cc-input" placeholder="e.g. Alex Rivera" required autocomplete="name" pattern="[A-Za-z\s]{2,50}" title="Letters and spaces only (2–50 characters)">
                </div>

                <div class="cc-form-grid">
                    <div class="cc-field">
                        <label for="regEmail" class="cc-label">Email Address <span class="cc-req">*</span></label>
                        <input type="email" name="email" id="regEmail" class="cc-input" placeholder="you@college.edu" required autocomplete="email">
                    </div>
                    <div class="cc-field">
                        <label for="regPhone" class="cc-label">Phone <span class="cc-opt">(optional)</span></label>
                        <input type="tel" name="phone" id="regPhone" class="cc-input" placeholder="+91 98765 43210" autocomplete="tel" pattern="^\+?[0-9\s-]{10,20}$" title="10 to 15 digits with optional leading +">
                        <span class="cc-hint">10–15 digits, optional +</span>
                    </div>
                </div>

                <div class="cc-field">
                    <label for="regDept" class="cc-label">Department / Affiliation <span class="cc-req">*</span></label>
                    <select name="department" id="regDept" class="cc-select" required>
                        <option value="">Select department or role</option>
                        <option value="MCA">MCA</option>
                        <option value="BCA">BCA</option>
                        <option value="BSc Computer Science">BSc Computer Science</option>
                        <option value="BSc Mathematics">BSc Mathematics</option>
                        <option value="Engineering">Engineering</option>
                        <option value="Arts &amp; Science">Arts &amp; Science</option>
                        <option value="Faculty">Faculty</option>
                        <option value="Staff">Staff</option>
                        <option value="Other">Other</option>
                    </select>
                </div>

                <div class="cc-field">
                    <label for="regPassword" class="cc-label">Password <span class="cc-req">*</span></label>
                    <div class="cc-input-wrap">
                        <input type="password" name="password" id="regPassword" class="cc-input"
                               placeholder="Minimum 6 chars, 1 uppercase, 1 digit"
                               required minlength="6"
                               pattern="(?=.*[A-Z])(?=.*\d).{6,}"
                               title="At least 6 characters, one uppercase letter, and one digit"
                               autocomplete="new-password"
                               oninput="CampusCare.checkPasswordStrength(this, 'regPwHint')">
                        <button type="button" class="cc-pw-toggle" onclick="CampusCare.togglePassword('regPassword', this)" aria-label="Show password">
                            <i class="fas fa-eye"></i>
                        </button>
                    </div>
                    <div id="regPwHint"></div>
                </div>

                <button type="submit" id="registerSubmitBtn" class="cc-btn cc-btn-primary cc-btn-lg cc-btn-block" style="margin-top:0.5rem;">
                    <i class="fas fa-user-plus"></i> Create Account
                </button>
            </form>

            <p style="text-align:center;margin-top:1.375rem;font-size:0.85rem;color:var(--cc-text-secondary);">
                Already registered? <a href="<%= ctx %>/login.jsp" style="font-weight:600;">Sign in here</a>
            </p>
        </div>
    </main>
</div>

<script>
document.getElementById('registerForm').addEventListener('submit', function() {
    var btn = document.getElementById('registerSubmitBtn');
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Creating account...';
});
</script>
</body>
</html>
