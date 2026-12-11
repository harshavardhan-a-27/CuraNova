package com.hospital.util;

import java.io.UnsupportedEncodingException;
import java.net.URLEncoder;
import java.security.MessageDigest;
import java.security.SecureRandom;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpSession;

/**
 * Shared web helpers for HTML/JSON escaping, CSRF tokens, and flash messages.
 */
public final class WebUtil {

    public static final String CSRF_SESSION_KEY = "CN_CSRF_TOKEN";
    public static final String FLASH_SUCCESS_KEY = "CN_FLASH_OK";
    public static final String FLASH_ERROR_KEY = "CN_FLASH_ERR";
    private static final SecureRandom RNG = new SecureRandom();

    private WebUtil() {
    }

    public static String esc(Object value) {
        if (value == null) {
            return "";
        }
        String s = value.toString();
        StringBuilder sb = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&': sb.append("&amp;"); break;
                case '<': sb.append("&lt;"); break;
                case '>': sb.append("&gt;"); break;
                case '"': sb.append("&quot;"); break;
                case '\'': sb.append("&#39;"); break;
                default: sb.append(c);
            }
        }
        return sb.toString();
    }

    public static String escJson(Object value) {
        if (value == null) {
            return "";
        }
        String s = value.toString();
        StringBuilder sb = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '\\': sb.append("\\\\"); break;
                case '"': sb.append("\\\""); break;
                case '\b': sb.append("\\b"); break;
                case '\f': sb.append("\\f"); break;
                case '\n': sb.append("\\n"); break;
                case '\r': sb.append("\\r"); break;
                case '\t': sb.append("\\t"); break;
                default:
                    if (c < 0x20) {
                        sb.append(String.format("\\u%04x", (int) c));
                    } else {
                        sb.append(c);
                    }
            }
        }
        return sb.toString();
    }

    public static String urlEncode(String value) {
        try {
            return URLEncoder.encode(value == null ? "" : value, "UTF-8");
        } catch (UnsupportedEncodingException e) {
            return "";
        }
    }

    public static String trimToEmpty(String s) {
        return s == null ? "" : s.trim();
    }

    public static String trimToNull(String s) {
        if (s == null) return null;
        String t = s.trim();
        return t.isEmpty() ? null : t;
    }

    public static Integer parseIntOrNull(String s) {
        if (s == null || s.trim().isEmpty()) return null;
        try {
            return Integer.valueOf(s.trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    public static String ensureCsrfToken(HttpSession session) {
        Object existing = session.getAttribute(CSRF_SESSION_KEY);
        if (existing instanceof String && !((String) existing).isEmpty()) {
            return (String) existing;
        }
        byte[] bytes = new byte[24];
        RNG.nextBytes(bytes);
        StringBuilder sb = new StringBuilder(bytes.length * 2);
        for (byte b : bytes) {
            sb.append(String.format("%02x", b));
        }
        String token = sb.toString();
        session.setAttribute(CSRF_SESSION_KEY, token);
        return token;
    }

    public static String getCsrfToken(HttpServletRequest request) {
        HttpSession session = request.getSession(true);
        return ensureCsrfToken(session);
    }

    public static boolean isValidCsrfToken(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session == null) return false;
        Object expectedObj = session.getAttribute(CSRF_SESSION_KEY);
        if (!(expectedObj instanceof String)) return false;
        String expected = (String) expectedObj;

        String provided = request.getHeader("X-CSRF-Token");
        if (provided == null || provided.isEmpty()) {
            provided = request.getParameter("_csrf");
        }
        if (provided == null || provided.isEmpty()) {
            return false;
        }
        return MessageDigest.isEqual(
            expected.getBytes(java.nio.charset.StandardCharsets.UTF_8),
            provided.getBytes(java.nio.charset.StandardCharsets.UTF_8)
        );
    }

    public static void setFlashSuccess(HttpSession session, String msg) {
        session.setAttribute(FLASH_SUCCESS_KEY, msg);
    }

    public static void setFlashError(HttpSession session, String msg) {
        session.setAttribute(FLASH_ERROR_KEY, msg);
    }

    public static String consumeFlashSuccess(HttpSession session) {
        if (session == null) return "";
        Object val = session.getAttribute(FLASH_SUCCESS_KEY);
        session.removeAttribute(FLASH_SUCCESS_KEY);
        return val == null ? "" : val.toString();
    }

    public static String consumeFlashError(HttpSession session) {
        if (session == null) return "";
        Object val = session.getAttribute(FLASH_ERROR_KEY);
        session.removeAttribute(FLASH_ERROR_KEY);
        return val == null ? "" : val.toString();
    }
}
