<%@ page pageEncoding="UTF-8" %>
<%@ page import="com.campuscare.util.CsrfUtil" %>
<input type="hidden" name="<%= CsrfUtil.PARAM_NAME %>" value="<%= CsrfUtil.getToken(session) %>">
