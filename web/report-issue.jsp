<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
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
    String ctx = request.getContextPath();
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <jsp:include page="includes/head-assets.jsp"/>
    <title>Report Issue — CampusCare</title>
</head>
<body>
<div class="cc-shell">
    <jsp:include page="includes/user-nav.jsp"/>
    <div class="cc-main-wrap">
        <jsp:include page="includes/topbar.jsp">
            <jsp:param name="pageTitle" value="Report New Issue"/>
            <jsp:param name="sectionLabel" value="Campus Portal"/>
        </jsp:include>

        <main class="cc-page-container">
            <div class="cc-page-head">
                <div>
                    <h1>Submit Maintenance Complaint</h1>
                    <p>Provide accurate location details and an optional photo so technicians can resolve it quickly.</p>
                </div>
                <div class="cc-page-actions">
                    <a href="<%= ctx %>/my-complaints.jsp" class="cc-btn cc-btn-outline">
                        <i class="fas fa-clipboard-list"></i> My Complaints
                    </a>
                </div>
            </div>

            <div class="cc-bento">
                <!-- Submission Form Bento Card (8 cols) -->
                <section class="cc-card cc-span-8">
                    <div class="cc-card-header">
                        <div class="cc-card-title"><i class="fas fa-file-circle-plus"></i> Complaint Details</div>
                        <span class="cc-tag cc-tag-blue">Initial Status: Pending</span>
                    </div>
                    <div class="cc-card-body">
                        <jsp:include page="includes/toast-alerts.jsp"/>

                        <form action="<%= ctx %>/ReportIssueServlet" method="post" enctype="multipart/form-data" id="reportIssueForm">
                            <jsp:include page="includes/csrf-field.jsp"/>
                            <div class="cc-field">
                                <label for="issueTitle" class="cc-label">Issue Title / Summary <span class="cc-req">*</span></label>
                                <input type="text" name="title" id="issueTitle" class="cc-input" placeholder="e.g. Flickering overhead projector in Room 302" required maxlength="255">
                            </div>

                            <div class="cc-form-grid">
                                <div class="cc-field">
                                    <label for="issueCategory" class="cc-label">Category <span class="cc-req">*</span></label>
                                    <select name="category" id="issueCategory" class="cc-select" required>
                                        <option value="">Select category</option>
                                        <option value="IT &amp; Network">IT &amp; Network</option>
                                        <option value="Electrical">Electrical</option>
                                        <option value="Plumbing">Plumbing</option>
                                        <option value="Infrastructure">Infrastructure</option>
                                        <option value="Cleanliness">Cleanliness</option>
                                        <option value="Other">Other</option>
                                    </select>
                                </div>

                                <div class="cc-field">
                                    <label for="issueLocation" class="cc-label">Building / Room Location <span class="cc-req">*</span></label>
                                    <input type="text" name="location" id="issueLocation" class="cc-input" placeholder="e.g. Academic Block B, Lab 301" required maxlength="255">
                                </div>
                            </div>

                            <div class="cc-field">
                                <span class="cc-label" style="font-size:0.75rem;color:var(--cc-text-secondary);font-weight:500;">Quick Campus Location Presets:</span>
                                <div class="cc-chip-group">
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Academic Block A, ')">Academic Block A</button>
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Computer Lab 301, Block B')">Computer Lab 301</button>
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Central Library, ')">Central Library</button>
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Mechanical Workshop, ')">Mechanical Workshop</button>
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Main Auditorium, ')">Main Auditorium</button>
                                    <button type="button" class="cc-chip-btn" onclick="setLocationPreset('Hostel Block, ')">Hostel Block</button>
                                </div>
                            </div>

                            <div class="cc-field">
                                <label for="issueDesc" class="cc-label">
                                    <span>Detailed Description</span>
                                    <span class="cc-opt">(optional)</span>
                                </label>
                                <textarea name="description" id="issueDesc" class="cc-textarea" rows="4" placeholder="Describe what happened, safety risks, or specific equipment affected..."></textarea>
                            </div>

                            <div class="cc-field">
                                <label class="cc-label">
                                    <span>Photo Evidence</span>
                                    <span class="cc-opt">(JPG or PNG, max 10MB)</span>
                                </label>

                                <label for="imageUpload" class="cc-dropzone" id="dropArea">
                                    <span class="cc-dropzone-icon"><i class="fas fa-cloud-upload-alt"></i></span>
                                    <span class="cc-dropzone-title">Click to upload or drag &amp; drop an image</span>
                                    <span class="cc-dropzone-sub">Clear photos help maintenance staff bring the right tools</span>
                                </label>
                                <input type="file" id="imageUpload" name="image" accept="image/jpeg,image/png,image/jpg" class="cc-sr-only">

                                <div class="cc-upload-preview" id="uploadPreviewWrap">
                                    <img id="uploadThumb" class="cc-upload-thumb" src="" alt="Upload preview">
                                    <div class="cc-upload-meta">
                                        <strong id="uploadFileName">image.jpg</strong>
                                        <span id="uploadFileSize">0 KB</span>
                                    </div>
                                    <button type="button" class="cc-btn cc-btn-danger cc-btn-sm" onclick="clearImageUpload()">
                                        <i class="fas fa-times"></i> Remove
                                    </button>
                                </div>
                                <span id="uploadError" class="cc-field-error"></span>
                            </div>

                            <div class="cc-form-actions">
                                <a href="<%= ctx %>/user-dashboard.jsp" class="cc-btn cc-btn-outline">Cancel</a>
                                <button type="submit" id="submitIssueBtn" class="cc-btn cc-btn-primary">
                                    <i class="fas fa-paper-plane"></i> Submit Complaint
                                </button>
                            </div>
                        </form>
                    </div>
                </section>

                <!-- Guidance Bento Stack (4 cols) -->
                <div class="cc-span-4" style="display:flex;flex-direction:column;gap:1.125rem;">
                    <section class="cc-card">
                        <div class="cc-card-header">
                            <div class="cc-card-title"><i class="fas fa-route"></i> What Happens Next</div>
                        </div>
                        <div class="cc-card-body">
                            <div class="cc-timeline">
                                <div class="cc-timeline-step current">
                                    <div class="cc-timeline-node"><i class="fas fa-1"></i></div>
                                    <div class="cc-timeline-content">
                                        <strong>Logged as Pending</strong>
                                        <span>Your complaint receives a reference ID and enters the admin triage queue.</span>
                                    </div>
                                </div>
                                <div class="cc-timeline-step">
                                    <div class="cc-timeline-node"><i class="fas fa-2"></i></div>
                                    <div class="cc-timeline-content">
                                        <strong>Specialist Assigned</strong>
                                        <span>Admin dispatches a technician matching the selected category.</span>
                                    </div>
                                </div>
                                <div class="cc-timeline-step">
                                    <div class="cc-timeline-node"><i class="fas fa-3"></i></div>
                                    <div class="cc-timeline-content">
                                        <strong>In Progress &amp; Resolved</strong>
                                        <span>Track status updates and resolution remarks in Track Complaints.</span>
                                    </div>
                                </div>
                                <div class="cc-timeline-step">
                                    <div class="cc-timeline-node"><i class="fas fa-4"></i></div>
                                    <div class="cc-timeline-content">
                                        <strong>Rate the Service</strong>
                                        <span>Provide a 1–5 star satisfaction rating once fixed.</span>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </section>

                    <section class="cc-card">
                        <div class="cc-card-header">
                            <div class="cc-card-title"><i class="fas fa-lightbulb"></i> Reporting Tips</div>
                        </div>
                        <div class="cc-card-body" style="font-size:0.825rem;color:var(--cc-text-secondary);display:flex;flex-direction:column;gap:0.65rem;">
                            <div><strong style="color:var(--cc-text);">Be specific about location:</strong> Include building block, floor number, and room/lab number.</div>
                            <div><strong style="color:var(--cc-text);">Choose the right category:</strong> Technician auto-suggestions depend on your selected category.</div>
                            <div><strong style="color:var(--cc-text);">Note on withdrawal:</strong> You can withdraw a complaint while its status is still <em>Pending</em>.</div>
                        </div>
                    </section>
                </div>
            </div>
        </main>
    </div>
</div>

<script>
var fileInput = document.getElementById('imageUpload');
var dropArea = document.getElementById('dropArea');
var previewWrap = document.getElementById('uploadPreviewWrap');
var uploadThumb = document.getElementById('uploadThumb');
var uploadFileName = document.getElementById('uploadFileName');
var uploadFileSize = document.getElementById('uploadFileSize');
var uploadError = document.getElementById('uploadError');

function setLocationPreset(prefix) {
    var loc = document.getElementById('issueLocation');
    if (!loc) return;
    loc.value = prefix;
    loc.focus();
}

function handleSelectedFile(file) {
    uploadError.textContent = '';
    uploadError.classList.remove('visible');
    if (!file) {
        previewWrap.classList.remove('visible');
        return;
    }
    var validTypes = ['image/jpeg', 'image/png', 'image/jpg'];
    var extOk = /\.(jpe?g|png)$/i.test(file.name);
    if (validTypes.indexOf(file.type) === -1 && !extOk) {
        uploadError.textContent = 'Only JPG and PNG images are supported.';
        uploadError.classList.add('visible');
        clearImageUpload(true);
        return;
    }
    if (file.size > 10 * 1024 * 1024) {
        uploadError.textContent = 'Image exceeds the 10MB size limit.';
        uploadError.classList.add('visible');
        clearImageUpload(true);
        return;
    }
    uploadFileName.textContent = file.name;
    uploadFileSize.textContent = (file.size < 1024 * 1024)
        ? Math.max(1, Math.round(file.size / 1024)) + ' KB'
        : (file.size / (1024 * 1024)).toFixed(2) + ' MB';

    var reader = new FileReader();
    reader.onload = function(e) {
        uploadThumb.src = e.target.result;
        previewWrap.classList.add('visible');
    };
    reader.readAsDataURL(file);
}

function clearImageUpload(keepError) {
    fileInput.value = '';
    uploadThumb.src = '';
    previewWrap.classList.remove('visible');
    if (!keepError) {
        uploadError.textContent = '';
        uploadError.classList.remove('visible');
    }
}

fileInput.addEventListener('change', function() {
    handleSelectedFile(this.files && this.files[0]);
});

['dragenter', 'dragover'].forEach(function(evt) {
    dropArea.addEventListener(evt, function(e) {
        e.preventDefault();
        dropArea.classList.add('is-dragover');
    });
});
['dragleave', 'drop'].forEach(function(evt) {
    dropArea.addEventListener(evt, function(e) {
        e.preventDefault();
        dropArea.classList.remove('is-dragover');
    });
});
dropArea.addEventListener('drop', function(e) {
    var files = e.dataTransfer && e.dataTransfer.files;
    if (files && files.length > 0) {
        try {
            var dt = new DataTransfer();
            dt.items.add(files[0]);
            fileInput.files = dt.files;
        } catch (err) {}
        handleSelectedFile(files[0]);
    }
});

document.getElementById('reportIssueForm').addEventListener('submit', function() {
    var btn = document.getElementById('submitIssueBtn');
    btn.disabled = true;
    btn.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Submitting...';
});
</script>
</body>
</html>
