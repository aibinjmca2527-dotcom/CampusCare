package com.campuscare.filter;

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

/**
 * Applies defensive HTTP security headers and checks same-origin headers
 * on state-changing POST requests when Origin or Referer is supplied.
 */
@WebFilter("/*")
public class SecurityHeadersFilter implements Filter {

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

        if ("POST".equalsIgnoreCase(request.getMethod()) && !isSameOriginIfPresent(request)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN, "Cross-origin POST blocked.");
            return;
        }

        chain.doFilter(request, response);
    }

    private boolean isSameOriginIfPresent(HttpServletRequest request) {
        String source = request.getHeader("Origin");
        if (source == null || source.trim().isEmpty() || "null".equalsIgnoreCase(source.trim())) {
            source = request.getHeader("Referer");
        }
        if (source == null || source.trim().isEmpty()) {
            return true;
        }
        try {
            URI srcUri = URI.create(source.trim());
            String srcHost = srcUri.getHost();
            if (srcHost == null) {
                return false;
            }
            String serverHost = request.getServerName();
            if (!srcHost.equalsIgnoreCase(serverHost)) {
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
