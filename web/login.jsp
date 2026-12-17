<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
<%
    String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Sign In — CampusCare</title>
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
                    <span style="color:rgba(255,255,255,0.72);">Smart Campus Operations</span>
                </span>
            </a>
            <h2>Unified campus grievance &amp; facility desk</h2>
            <p>Sign in with your institutional account to report infrastructure issues, monitor maintenance progress, or manage campus operations.</p>

            <div class="cc-auth-feature-list">
                <div class="cc-auth-feature">
                    <i class="fas fa-route"></i>
                    <div>
                        <strong>End-to-End Ticket Tracking</strong>
                        <span>Follow every request from submission to technician assignment and verified resolution.</span>
                    </div>
                </div>
                <div class="cc-auth-feature">
                    <i class="fas fa-camera"></i>
                    <div>
                        <strong>Photo-Backed Reporting</strong>
                        <span>Attach defect photos and exact building details for faster field repairs.</span>
                    </div>
                </div>
                <div class="cc-auth-feature">
                    <i class="fas fa-chart-pie"></i>
                    <div>
                        <strong>Administrative Analytics</strong>
                        <span>Real-time category, department, and resolution metrics for campus governance.</span>
                    </div>
                </div>
            </div>
        </div>
        <div style="font-size:0.775rem;color:rgba(255,255,255,0.65);">
            CampusCare Institutional Portal &bull; Secure Session Access
        </div>
    </aside>

    <main class="cc-auth-main">
        <div style="width:100%;max-width:440px;margin-bottom:1.25rem;display:flex;align-items:center;justify-content:space-between;">
            <a href="<%= ctx %>/index.jsp" class="cc-btn cc-btn-ghost cc-btn-sm">
                <i class="fas fa-arrow-left"></i> Back to Portal
            </a>
            <span class="cc-tag cc-tag-navy"><i class="fas fa-lock"></i> Secure Login</span>
        </div>

        <div class="cc-auth-card">
            <div style="margin-bottom:1.5rem;">
                <h1 style="font-size:1.375rem;font-weight:700;margin-bottom:0.35rem;">Welcome back</h1>
                <p style="font-size:0.875rem;color:var(--cc-text-secondary);">Enter your registered email and password to continue.</p>
            </div>

            <jsp:include page="includes/toast-alerts.jsp"/>

            <form action="<%= ctx %>/LoginServlet" method="post" id="loginForm">
                <div class="cc-field">
                    <label for="loginEmail" class="cc-label">Email Address <span class="cc-req">*</span></label>
                    <div class="cc-input-wrap cc-input-icon-left">
                        <i class="fas fa-envelope cc-input-prefix-icon"></i>
                        <input type="email" name="email" id="loginEmail" class="cc-input" placeholder="you@campuscare.com" required autocomplete="email">
                    </div>
                </div>

                <div class="cc-field">
                    <label for="loginPassword" class="cc-label">
                        <span>Password <span class="cc-req">*</span></span>
                        <a href="<%= ctx %>/forgot-password.jsp" style="font-size:0.775rem;font-weight:600;">Forgot password?</a>
                    </label>
                    <div class="cc-input-wrap cc-input-icon-left">
                        <i class="fas fa-key cc-input-prefix-icon"></i>
                        <input type="password" name="password" id="loginPassword" class="cc-input" placeholder="Enter your password" required autocomplete="current-password">
                        <button type="button" class="cc-pw-toggle" onclick="CampusCare.togglePassword('loginPassword', this)" aria-label="Show password">
                            <i class="fas fa-eye"></i>
                        </button>
                    </div>
                </div>

                <button type="submit" id="loginSubmitBtn" class="cc-btn cc-btn-primary cc-btn-lg cc-btn-block" style="margin-top:0.5rem;">
                    <i class="fas fa-sign-in-alt"></i> Sign In
                </button>
            </form>

            <p style="text-align:center;margin-top:1.375rem;font-size:0.85rem;color:var(--cc-text-secondary);">
                New to CampusCare? <a href="<%= ctx %>/register.jsp" style="font-weight:600;">Create an account</a>
            </p>
        </div>
    </main>
</div>

<script>
document.getElementById('loginForm').addEventListener('submit', function() {
    var btn = document.getElementById('loginSubmitBtn');
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Signing in...';
});
</script>
</body>
</html>
