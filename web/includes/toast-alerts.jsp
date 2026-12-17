<%@ taglib uri="http://java.sun.com/jsp/jstl/core" prefix="c" %>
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
<c:if test="${not empty sessionScope.successMsg}">
    <div class="cc-alert cc-alert-success" role="status" data-cc-toast="success" data-cc-toast-msg="<c:out value='${sessionScope.successMsg}'/>">
        <i class="fas fa-circle-check"></i>
        <div><c:out value="${sessionScope.successMsg}"/></div>
    </div>
    <% session.removeAttribute("successMsg"); %>
</c:if>
<c:if test="${not empty sessionScope.errorMsg}">
    <div class="cc-alert cc-alert-error" role="alert" data-cc-toast="error" data-cc-toast-msg="<c:out value='${sessionScope.errorMsg}'/>">
        <i class="fas fa-circle-exclamation"></i>
        <div><c:out value="${sessionScope.errorMsg}"/></div>
    </div>
    <% session.removeAttribute("errorMsg"); %>
</c:if>
<c:if test="${not empty sessionScope.profileSuccess}">
    <div class="cc-alert cc-alert-success" role="status" data-cc-toast="success" data-cc-toast-msg="<c:out value='${sessionScope.profileSuccess}'/>">
        <i class="fas fa-circle-check"></i>
        <div><c:out value="${sessionScope.profileSuccess}"/></div>
    </div>
    <% session.removeAttribute("profileSuccess"); %>
</c:if>
<c:if test="${not empty sessionScope.profileError}">
    <div class="cc-alert cc-alert-error" role="alert" data-cc-toast="error" data-cc-toast-msg="<c:out value='${sessionScope.profileError}'/>">
        <i class="fas fa-circle-exclamation"></i>
        <div><c:out value="${sessionScope.profileError}"/></div>
    </div>
    <% session.removeAttribute("profileError"); %>
</c:if>
<script>
document.addEventListener('DOMContentLoaded', function() {
    if (!window.CampusCare) return;
    document.querySelectorAll('[data-cc-toast]').forEach(function(el) {
        var msg = el.getAttribute('data-cc-toast-msg');
        var type = el.getAttribute('data-cc-toast');
        if (msg) CampusCare.toast(msg, type);
    });
});
</script>
