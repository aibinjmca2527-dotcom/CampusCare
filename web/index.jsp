<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*" %>
<%@ page import="com.campuscare.db.DBConnection" %>
<%@ include file="includes/helpers.jspf" %>
<%
    int resolvedCount = 0, totalIssues = 0, pendingCount = 0, assignedCount = 0, inProgressCount = 0, registeredUsers = 0, activeTechs = 0;
    Map<String, Integer> catCounts = new LinkedHashMap<>();
    catCounts.put("IT & Network", 0);
    catCounts.put("Electrical", 0);
    catCounts.put("Plumbing", 0);
    catCounts.put("Infrastructure", 0);
    catCounts.put("Cleanliness", 0);
    catCounts.put("Other", 0);
    List<String[]> recentPublic = new ArrayList<>();

    try (Connection conn = DBConnection.getConnection()) {
        if (conn != null) {
            Statement st = conn.createStatement();
            ResultSet rs = st.executeQuery("SELECT status, COUNT(*) as cnt FROM issues GROUP BY status");
            while (rs.next()) {
                String s = rs.getString("status");
                int c = rs.getInt("cnt");
                totalIssues += c;
                if ("Resolved".equals(s)) resolvedCount += c;
                else if ("Pending".equals(s)) pendingCount += c;
                else if ("Assigned".equals(s)) assignedCount += c;
                else if ("In Progress".equals(s)) inProgressCount += c;
            }
            rs = st.executeQuery("SELECT COUNT(*) FROM users WHERE role = 'user'");
            if (rs.next()) registeredUsers = rs.getInt(1);

            rs = st.executeQuery("SELECT COUNT(*) FROM technicians WHERE active = 1");
            if (rs.next()) activeTechs = rs.getInt(1);

            rs = st.executeQuery("SELECT category, COUNT(*) as cnt FROM issues GROUP BY category");
            while (rs.next()) {
                catCounts.put(rs.getString("category"), rs.getInt("cnt"));
            }

            rs = st.executeQuery(
                "SELECT id, title, category, location, status, updated_at FROM issues ORDER BY updated_at DESC LIMIT 4");
            while (rs.next()) {
                recentPublic.add(new String[]{
                    String.format("#%04d", rs.getInt("id")),
                    rs.getString("title"),
                    rs.getString("category"),
                    rs.getString("location"),
                    rs.getString("status"),
                    ccDateStr(rs.getTimestamp("updated_at"))
                });
            }
        }
    } catch (Exception e) { e.printStackTrace(); }

    int activeQueue = pendingCount + assignedCount + inProgressCount;
    int resolutionRate = totalIssues > 0 ? Math.round((resolvedCount * 100.0f) / totalIssues) : 0;
    String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>CampusCare — Smart Campus Issue Reporting &amp; Facility Management</title>
    <meta name="description" content="CampusCare streamlines campus facility issue reporting, technician dispatch, and resolution tracking for students, faculty, and administrators.">
</head>
<body>

<header class="cc-public-header">
    <div class="cc-public-header-inner">
        <a href="<%= ctx %>/index.jsp" style="display:flex;align-items:center;gap:0.75rem;text-decoration:none;">
            <span class="cc-brand-mark"><i class="fas fa-university"></i></span>
            <span class="cc-brand-text">
                <strong>CampusCare</strong>
                <span>Facility &amp; Grievance Portal</span>
            </span>
        </a>

        <nav aria-label="Public Navigation">
            <ul class="cc-public-nav">
                <li class="cc-public-nav-hide-sm"><a href="#overview" class="cc-public-nav-link">Overview</a></li>
                <li class="cc-public-nav-hide-sm"><a href="#categories" class="cc-public-nav-link">Categories</a></li>
                <li class="cc-public-nav-hide-sm"><a href="#workflow" class="cc-public-nav-link">Workflow</a></li>
                <li class="cc-public-nav-hide-sm"><a href="#walkthrough" class="cc-public-nav-link">Walkthrough</a></li>
                <% if (session.getAttribute("userId") != null) { %>
                    <li>
                        <a href="<%= ctx %>/<%= "admin".equals(session.getAttribute("userRole")) ? "admin-dashboard.jsp" : "user-dashboard.jsp" %>" class="cc-btn cc-btn-primary cc-btn-sm">
                            <i class="fas fa-th-large"></i> Dashboard
                        </a>
                    </li>
                    <li><a href="<%= ctx %>/LogoutServlet" class="cc-btn cc-btn-outline cc-btn-sm">Sign Out</a></li>
                <% } else { %>
                    <li><a href="<%= ctx %>/login.jsp" class="cc-btn cc-btn-ghost cc-btn-sm">Sign In</a></li>
                    <li><a href="<%= ctx %>/register.jsp" class="cc-btn cc-btn-primary cc-btn-sm">Get Started</a></li>
                <% } %>
            </ul>
        </nav>
    </div>
</header>

<main>
    <!-- Hero + Live Bento Grid Overview -->
    <section id="overview" class="cc-public-section">
        <div class="cc-bento">
            <!-- Hero Intro Card -->
            <div class="cc-card cc-span-7" style="padding:2.25rem;justify-content:space-between;">
                <div>
                    <span class="cc-eyebrow">
                        <i class="fas fa-shield-halved"></i> Institutional Campus Operations Platform
                    </span>
                    <h1 class="cc-hero-title">
                        Transparent campus maintenance, <span>built for accountability</span>
                    </h1>
                    <p style="font-size:1rem;color:var(--cc-text-secondary);max-width:560px;margin-bottom:1.75rem;">
                        CampusCare connects students, faculty members, and facility administrators in one unified workflow—from photo-backed reporting and technician dispatch to real-time resolution tracking.
                    </p>
                    <div style="display:flex;gap:0.75rem;flex-wrap:wrap;">
                        <% if (session.getAttribute("userId") != null) { %>
                            <a href="<%= ctx %>/<%= "admin".equals(session.getAttribute("userRole")) ? "admin-dashboard.jsp" : "report-issue.jsp" %>" class="cc-btn cc-btn-primary cc-btn-lg">
                                <i class="fas fa-arrow-right"></i>
                                <%= "admin".equals(session.getAttribute("userRole")) ? "Open Command Center" : "Submit New Complaint" %>
                            </a>
                        <% } else { %>
                            <a href="<%= ctx %>/register.jsp" class="cc-btn cc-btn-primary cc-btn-lg">
                                <i class="fas fa-user-plus"></i> Create Campus Account
                            </a>
                            <a href="<%= ctx %>/login.jsp" class="cc-btn cc-btn-outline cc-btn-lg">
                                <i class="fas fa-sign-in-alt"></i> Sign In to Portal
                            </a>
                        <% } %>
                    </div>
                </div>

                <div style="margin-top:2rem;padding-top:1.25rem;border-top:1px solid var(--cc-border);display:flex;gap:1.5rem;flex-wrap:wrap;">
                    <div style="display:flex;align-items:center;gap:0.5rem;font-size:0.8125rem;color:var(--cc-text-secondary);">
                        <i class="fas fa-check-circle" style="color:var(--cc-success);"></i> Role-based Student, Faculty &amp; Admin portals
                    </div>
                    <div style="display:flex;align-items:center;gap:0.5rem;font-size:0.8125rem;color:var(--cc-text-secondary);">
                        <i class="fas fa-check-circle" style="color:var(--cc-success);"></i> Photo evidence &amp; technician dispatch
                    </div>
                </div>
            </div>

            <!-- Live Platform Bento Telemetry -->
            <div class="cc-span-5" style="display:flex;flex-direction:column;gap:1rem;">
                <div class="cc-card cc-card-hero" style="padding:1.5rem;">
                    <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:0.875rem;">
                        <span style="font-size:0.75rem;font-weight:700;text-transform:uppercase;letter-spacing:0.06em;color:#A7C7E7;">
                            Live Database Telemetry
                        </span>
                        <span class="cc-tag" style="background:rgba(255,255,255,0.14);color:#FFFFFF;border-color:rgba(255,255,255,0.2);">
                            <i class="fas fa-database"></i> Real-time
                        </span>
                    </div>
                    <div style="display:flex;align-items:baseline;justify-content:space-between;gap:1rem;margin-bottom:0.75rem;">
                        <div>
                            <div class="cc-display cc-tabular" style="font-size:2.25rem;font-weight:800;color:#FFFFFF;"><%= resolutionRate %>%</div>
                            <div style="font-size:0.8125rem;color:rgba(255,255,255,0.8);">Overall Resolution Rate</div>
                        </div>
                        <div style="text-align:right;">
                            <div class="cc-display cc-tabular" style="font-size:1.5rem;font-weight:700;color:#FFFFFF;"><%= resolvedCount %> / <%= totalIssues %></div>
                            <div style="font-size:0.75rem;color:rgba(255,255,255,0.75);">Tickets Resolved</div>
                        </div>
                    </div>
                    <div class="cc-progress-track" style="background:rgba(255,255,255,0.16);border-color:transparent;">
                        <div class="cc-progress-fill success" style="width:<%= resolutionRate %>%;"></div>
                    </div>
                </div>

                <div class="cc-kpi-row" style="grid-template-columns:repeat(2,minmax(0,1fr));">
                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Active Queue</span>
                            <span class="cc-kpi-icon amber"><i class="fas fa-clock"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= activeQueue %></div>
                        <div class="cc-kpi-foot"><%= pendingCount %> pending • <%= inProgressCount %> active</div>
                    </div>
                    <div class="cc-kpi-card">
                        <div class="cc-kpi-top">
                            <span class="cc-kpi-label">Campus Users</span>
                            <span class="cc-kpi-icon blue"><i class="fas fa-users"></i></span>
                        </div>
                        <div class="cc-kpi-val"><%= registeredUsers %></div>
                        <div class="cc-kpi-foot"><%= activeTechs %> active technicians</div>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <!-- Bento Grid: Categories & Recent Campus Activity -->
    <section id="categories" class="cc-public-section" style="padding-top:0.5rem;">
        <div class="cc-bento">
            <!-- Category Breakdown Bento -->
            <div class="cc-card cc-span-7">
                <div class="cc-card-header">
                    <div>
                        <div class="cc-card-title"><i class="fas fa-layer-group"></i> Supported Maintenance Domains</div>
                        <div class="cc-card-subtitle">Live issue counts across campus facility categories</div>
                    </div>
                </div>
                <div class="cc-card-body">
                    <div class="cc-kpi-row" style="grid-template-columns:repeat(auto-fit,minmax(160px,1fr));">
                        <%
                            String[][] catMeta = {
                                {"IT & Network", "fa-wifi", "blue"},
                                {"Electrical", "fa-bolt", "amber"},
                                {"Plumbing", "fa-faucet-drip", "navy"},
                                {"Infrastructure", "fa-building", "progress"},
                                {"Cleanliness", "fa-broom", "green"},
                                {"Other", "fa-toolbox", "navy"}
                            };
                            for (String[] cm : catMeta) {
                                int cVal = catCounts.getOrDefault(cm[0], 0);
                        %>
                        <div class="cc-detail-box" style="display:flex;align-items:center;gap:0.75rem;">
                            <span class="cc-kpi-icon <%= cm[2] %>" style="width:36px;height:36px;font-size:0.875rem;">
                                <i class="fas <%= cm[1] %>"></i>
                            </span>
                            <div style="min-width:0;">
                                <strong style="display:block;font-size:0.8125rem;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;"><%= ccEsc(cm[0]) %></strong>
                                <span style="text-transform:none;letter-spacing:0;margin:0;"><%= cVal %> reported</span>
                            </div>
                        </div>
                        <% } %>
                    </div>
                </div>
            </div>

            <!-- Live Public Status Feed -->
            <div class="cc-card cc-span-5">
                <div class="cc-card-header">
                    <div>
                        <div class="cc-card-title"><i class="fas fa-stream"></i> Recent Campus Activity</div>
                        <div class="cc-card-subtitle">Latest ticket status updates</div>
                    </div>
                </div>
                <div class="cc-card-body" style="padding:0.5rem 1.25rem;">
                    <% if (recentPublic.isEmpty()) { %>
                        <div class="cc-empty" style="padding:2rem 1rem;">
                            <p style="margin:0;">No issues logged yet.</p>
                        </div>
                    <% } else {
                        for (String[] row : recentPublic) { %>
                        <div style="display:flex;align-items:center;justify-content:space-between;gap:0.75rem;padding:0.75rem 0;border-bottom:1px solid var(--cc-border);">
                            <div style="min-width:0;">
                                <div style="font-size:0.8125rem;font-weight:600;color:var(--cc-text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">
                                    <span class="cc-mono" style="color:var(--cc-text-secondary);margin-right:0.35rem;"><%= ccEsc(row[0]) %></span>
                                    <%= ccEsc(row[1]) %>
                                </div>
                                <div style="font-size:0.75rem;color:var(--cc-text-secondary);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">
                                    <i class="fas fa-map-marker-alt"></i> <%= ccEsc(row[3]) %>
                                </div>
                            </div>
                            <span class="cc-badge <%= ccStatusClass(row[4]) %>"><span class="cc-badge-dot"></span><%= ccEsc(row[4]) %></span>
                        </div>
                    <%  }
                       } %>
                </div>
            </div>
        </div>
    </section>

    <!-- Role Capabilities & Workflow Bento -->
    <section id="workflow" class="cc-public-section" style="padding-top:0.5rem;">
        <div class="cc-bento">
            <div class="cc-card cc-card-hover cc-span-4">
                <div class="cc-card-body">
                    <span class="cc-kpi-icon blue" style="margin-bottom:0.875rem;"><i class="fas fa-user-graduate"></i></span>
                    <h3 style="font-size:1.05rem;margin-bottom:0.4rem;">Students &amp; Faculty</h3>
                    <p style="font-size:0.875rem;color:var(--cc-text-secondary);margin-bottom:1rem;">
                        Submit classroom, lab, hostel, or campus complaints with photo evidence and monitor every lifecycle update in real time.
                    </p>
                    <span class="cc-tag cc-tag-blue">Report • Track • Rate</span>
                </div>
            </div>

            <div class="cc-card cc-card-hover cc-span-4">
                <div class="cc-card-body">
                    <span class="cc-kpi-icon navy" style="margin-bottom:0.875rem;"><i class="fas fa-user-shield"></i></span>
                    <h3 style="font-size:1.05rem;margin-bottom:0.4rem;">Facility Administrators</h3>
                    <p style="font-size:0.875rem;color:var(--cc-text-secondary);margin-bottom:1rem;">
                        Analyze category and department trends, filter pending requests, dispatch trade technicians, and govern campus accounts.
                    </p>
                    <span class="cc-tag cc-tag-navy">Triage • Dispatch • Analyze</span>
                </div>
            </div>

            <div class="cc-card cc-card-hover cc-span-4">
                <div class="cc-card-body">
                    <span class="cc-kpi-icon green" style="margin-bottom:0.875rem;"><i class="fas fa-hard-hat"></i></span>
                    <h3 style="font-size:1.05rem;margin-bottom:0.4rem;">Maintenance Operations</h3>
                    <p style="font-size:0.875rem;color:var(--cc-text-secondary);margin-bottom:1rem;">
                        Auto-matched technicians by trade category receive location details, issue photos, and structured resolution tracking.
                    </p>
                    <span class="cc-tag cc-tag-green">Specialist Roster • Feedback</span>
                </div>
            </div>
        </div>
    </section>

    <!-- Video Walkthrough Bento Card -->
    <section id="walkthrough" class="cc-public-section" style="padding-top:0.5rem;">
        <div class="cc-card">
            <div class="cc-card-header">
                <div>
                    <div class="cc-card-title"><i class="fas fa-circle-play"></i> System Walkthrough</div>
                    <div class="cc-card-subtitle">See the complete issue reporting and administrative dispatch lifecycle</div>
                </div>
                <a href="<%= ctx %>/register.jsp" class="cc-btn cc-btn-tonal cc-btn-sm">Try CampusCare</a>
            </div>
            <div class="cc-card-body">
                <div class="cc-video-frame" style="max-width:880px;margin:0 auto;">
                    <video id="tutorialVideo" width="100%" preload="metadata" playsinline poster="<%= ctx %>/images/video-thumbnail.jpg">
                        <source src="<%= ctx %>/videos/tutorial.mp4" type="video/mp4">
                        Your browser does not support HTML5 video playback.
                    </video>
                    <div id="videoOverlay" class="cc-video-overlay" onclick="playTutorialVideo()" role="button" tabindex="0" aria-label="Play walkthrough video">
                        <div class="cc-video-trigger">
                            <span class="cc-play-btn"><i class="fas fa-play"></i></span>
                            <span class="cc-video-label-full">Watch Walkthrough &bull; 0:40</span>
                            <span class="cc-video-label-short">Play &bull; 0:40</span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>
</main>

<footer class="cc-public-footer">
    <div style="max-width:1240px;margin:0 auto;display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:1rem;">
        <div>
            <strong style="color:var(--cc-navy);">CampusCare</strong> — Smart Campus Issue Reporting &amp; Facility Management
        </div>
        <div>MCA SDG Project &bull; Sustainable Campus Initiative</div>
    </div>
</footer>

<script>
function playTutorialVideo() {
    var video = document.getElementById('tutorialVideo');
    var overlay = document.getElementById('videoOverlay');
    if (video && overlay) {
        video.controls = true;
        overlay.style.display = 'none';
        var playPromise = video.play();
        if (playPromise && typeof playPromise.catch === 'function') {
            playPromise.catch(function() {
                overlay.style.display = 'flex';
            });
        }
    }
}
var vidOverlay = document.getElementById('videoOverlay');
if (vidOverlay) {
    vidOverlay.addEventListener('keydown', function(e) {
        if (e.key === 'Enter' || e.key === ' ') {
            e.preventDefault();
            playTutorialVideo();
        }
    });
}
</script>
</body>
</html>
