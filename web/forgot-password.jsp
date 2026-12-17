<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%
    String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Reset Password — CampusCare</title>
</head>
<body>
<div class="cc-auth-shell">
    <aside class="cc-auth-aside">
        <div>
            <a href="<%= ctx %>/index.jsp" style="display:inline-flex;align-items:center;gap:0.75rem;color:#FFFFFF;text-decoration:none;margin-bottom:2.5rem;">
                <span class="cc-brand-mark" style="background:rgba(255,255,255,0.16);border:1px solid rgba(255,255,255,0.2);">
                    <i class="fas fa-university"></i>
                </span>
                <span class="cc-brand-text">
                    <strong style="color:#FFFFFF;">CampusCare</strong>
                    <span style="color:rgba(255,255,255,0.72);">Account Recovery</span>
                </span>
            </a>
            <h2>Automated credential recovery</h2>
            <p>Request a temporary password dispatched to your registered campus email address via SMTP.</p>
        </div>
        <div style="font-size:0.775rem;color:rgba(255,255,255,0.65);">
            Change your temporary password anytime under Profile Settings.
        </div>
    </aside>

    <main class="cc-auth-main">
        <div style="width:100%;max-width:440px;margin-bottom:1.25rem;display:flex;align-items:center;justify-content:space-between;">
            <a href="<%= ctx %>/login.jsp" class="cc-btn cc-btn-ghost cc-btn-sm">
                <i class="fas fa-arrow-left"></i> Back to Sign In
            </a>
            <span class="cc-tag cc-tag-navy"><i class="fas fa-envelope"></i> Password Recovery</span>
        </div>

        <div class="cc-auth-card">
            <div style="margin-bottom:1.35rem;">
                <h1 style="font-size:1.375rem;font-weight:700;margin-bottom:0.35rem;">Forgot Password</h1>
                <p style="font-size:0.875rem;color:var(--cc-text-secondary);">Enter your registered email to receive a new temporary password.</p>
            </div>

            <c:if test="${not empty error}">
                <div class="cc-alert cc-alert-error" role="alert">
                    <i class="fas fa-circle-exclamation"></i>
                    <div><c:out value="${error}"/></div>
                </div>
            </c:if>
            <c:if test="${not empty success}">
                <div class="cc-alert cc-alert-success" role="status">
                    <i class="fas fa-circle-check"></i>
                    <div><c:out value="${success}"/></div>
                </div>
            </c:if>

            <form id="resetForm" action="<%= ctx %>/ForgotPasswordServlet" method="post" onsubmit="return handleResetSubmit()">
                <div class="cc-field">
                    <label for="resetEmail" class="cc-label">Registered Email Address <span class="cc-req">*</span></label>
                    <div class="cc-input-wrap cc-input-icon-left">
                        <i class="fas fa-envelope cc-input-prefix-icon"></i>
                        <input type="email" name="email" id="resetEmail" class="cc-input" placeholder="you@college.edu" required autocomplete="email">
                    </div>
                </div>

                <button type="submit" id="resetBtn" class="cc-btn cc-btn-primary cc-btn-lg cc-btn-block">
                    <i class="fas fa-paper-plane"></i> Send Temporary Password
                </button>
            </form>

            <p style="text-align:center;margin-top:1.375rem;font-size:0.85rem;color:var(--cc-text-secondary);">
                Remembered your password? <a href="<%= ctx %>/login.jsp" style="font-weight:600;">Sign in</a>
            </p>
        </div>
    </main>
</div>

<script>
function handleResetSubmit() {
    var btn = document.getElementById('resetBtn');
    if (btn.disabled) return false;
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Sending email...';
    return true;
}
</script>
</body>
</html>
