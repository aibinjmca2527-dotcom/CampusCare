package com.campuscare.filter;

import com.campuscare.util.CsrfUtil;
import java.io.IOException;
import java.net.URI;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * Applies defensive HTTP security headers, Content-Security-Policy,
 * same-origin validation, and per-session CSRF token validation on authenticated POSTs.
 */
@WebFilter("/*")
public class SecurityHeadersFilter implements Filter {

    private static final String CSP_POLICY =
            "default-src 'self'; "
            + "script-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net; "
            + "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com https://cdnjs.cloudflare.com; "
            + "font-src 'self' https://fonts.gstatic.com https://cdnjs.cloudflare.com data:; "
            + "img-src 'self' data: blob:; "
            + "media-src 'self'; "
            + "connect-src 'self'; "
            + "frame-ancestors 'self'; "
            + "base-uri 'self'; "
            + "form-action 'self'";

    @Override
    public void init(FilterConfig filterConfig) throws ServletException {
    }

    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest request = (HttpServletRequest) req;
        HttpServletResponse response = (HttpServletResponse) res;

        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setHeader("X-Frame-Options", "SAMEORIGIN");
        response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
        response.setHeader("Permissions-Policy", "camera=(), microphone=(), geolocation=()");
        response.setHeader("Content-Security-Policy", CSP_POLICY);

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            if (!isSameOriginIfPresent(request)) {
                response.sendError(HttpServletResponse.SC_FORBIDDEN, "Cross-origin POST blocked.");
                return;
            }

            // Enforce CSRF token for authenticated non-multipart POST requests
            // (Multipart servlets enforce CsrfUtil.isValid directly after @MultipartConfig parsing)
            HttpSession session = request.getSession(false);
            boolean isAuthenticated = session != null && session.getAttribute("userId") != null;
            String contentType = request.getContentType();
            boolean isMultipart = contentType != null && contentType.toLowerCase().startsWith("multipart/");
            if (isAuthenticated && !isMultipart && !CsrfUtil.isValid(request)) {
                response.sendError(HttpServletResponse.SC_FORBIDDEN, "Invalid or missing CSRF token.");
                return;
            }
        }

        chain.doFilter(request, response);
    }

    private boolean isSameOriginIfPresent(HttpServletRequest request) {
        String origin = request.getHeader("Origin");
        if (origin != null) {
            String trimmed = origin.trim();
            if (trimmed.isEmpty() || "null".equalsIgnoreCase(trimmed)) {
                // Reject sandboxed/opaque Origin: null on POST
                return false;
            }
            return matchesServerOrigin(trimmed, request);
        }

        String referer = request.getHeader("Referer");
        if (referer != null && !referer.trim().isEmpty()) {
            return matchesServerOrigin(referer.trim(), request);
        }

        return true;
    }

    private boolean matchesServerOrigin(String sourceUrl, HttpServletRequest request) {
        try {
            URI srcUri = URI.create(sourceUrl);
            String srcHost = srcUri.getHost();
            if (srcHost == null || !srcHost.equalsIgnoreCase(request.getServerName())) {
                return false;
            }
            int srcPort = srcUri.getPort();
            if (srcPort != -1 && srcPort != request.getServerPort()) {
                return false;
            }
            return true;
        } catch (IllegalArgumentException e) {
            return false;
        }
    }

    @Override
    public void destroy() {
    }
}
