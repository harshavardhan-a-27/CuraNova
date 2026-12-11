package com.hospital.filter;

import com.hospital.util.WebUtil;
import java.io.IOException;
import javax.servlet.Filter;
import javax.servlet.FilterChain;
import javax.servlet.FilterConfig;
import javax.servlet.ServletException;
import javax.servlet.ServletRequest;
import javax.servlet.ServletResponse;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * Central security filter enforcing UTF-8 encoding, HTTP security headers,
 * authentication, cache-control on protected pages, and CSRF validation.
 */
public class AppSecurityFilter implements Filter {

    @Override
    public void init(FilterConfig filterConfig) throws ServletException {
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse res = (HttpServletResponse) response;

        req.setCharacterEncoding("UTF-8");
        res.setCharacterEncoding("UTF-8");

        res.setHeader("X-Content-Type-Options", "nosniff");
        res.setHeader("X-Frame-Options", "SAMEORIGIN");
        res.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");

        String ctx = req.getContextPath();
        String uri = req.getRequestURI();
        String path = uri.startsWith(ctx) ? uri.substring(ctx.length()) : uri;

        if (isStaticAsset(path)) {
            chain.doFilter(request, response);
            return;
        }

        boolean isPublic = "/login.jsp".equals(path)
            || "/logout.jsp".equals(path)
            || path.startsWith("/error/");

        HttpSession session = req.getSession(false);
        boolean authenticated = session != null && session.getAttribute("adminUser") != null;

        if (!isPublic && !authenticated) {
            if (isAjaxOrApi(req, path)) {
                res.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                res.setContentType("text/plain;charset=UTF-8");
                res.getWriter().write("UNAUTHORIZED");
            } else {
                res.sendRedirect(ctx + "/login.jsp");
            }
            return;
        }

        if (authenticated || "/login.jsp".equals(path)) {
            res.setHeader("Cache-Control", "no-store, no-cache, must-revalidate");
            res.setHeader("Pragma", "no-cache");
            res.setDateHeader("Expires", 0);
            String token = WebUtil.getCsrfToken(req);
            req.setAttribute("csrfToken", token);
        }

        String method = req.getMethod();
        if ("POST".equalsIgnoreCase(method) || "PUT".equalsIgnoreCase(method) || "DELETE".equalsIgnoreCase(method)) {
            if (!isPublic && !WebUtil.isValidCsrfToken(req)) {
                if (isAjaxOrApi(req, path)) {
                    res.setStatus(HttpServletResponse.SC_FORBIDDEN);
                    res.setContentType("text/plain;charset=UTF-8");
                    res.getWriter().write("INVALID_CSRF");
                } else {
                    res.sendError(HttpServletResponse.SC_FORBIDDEN, "Invalid or missing security token.");
                }
                return;
            }
        }

        chain.doFilter(request, response);
    }

    @Override
    public void destroy() {
    }

    private boolean isStaticAsset(String path) {
        return path.startsWith("/css/") || path.startsWith("/js/") || path.endsWith(".ico");
    }

    private boolean isAjaxOrApi(HttpServletRequest req, String path) {
        if (path.startsWith("/api/")) return true;
        if ("1".equals(req.getParameter("ajax"))) return true;
        String action = req.getParameter("action");
        if ("update".equals(action) || "delete".equals(action)) return true;
        return "XMLHttpRequest".equalsIgnoreCase(req.getHeader("X-Requested-With"));
    }
}
