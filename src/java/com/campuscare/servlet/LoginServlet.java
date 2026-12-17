package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import com.campuscare.util.CsrfUtil;
import com.campuscare.util.PasswordUtil;
import com.campuscare.util.RateLimitUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {

    private static final int MAX_FAILED_ATTEMPTS = 10;
    private static final long WINDOW_MS = 5 * 60 * 1000L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String email = request.getParameter("email");
        String password = request.getParameter("password");

        if (email == null || email.trim().isEmpty() || password == null || password.isEmpty()) {
            request.setAttribute("error", "Email and password are required.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        String trimmedEmail = email.trim().toLowerCase();
        String rateKey = "login:" + RateLimitUtil.clientIp(request) + ":" + trimmedEmail;
        if (RateLimitUtil.isBlocked(rateKey, MAX_FAILED_ATTEMPTS, WINDOW_MS)) {
            request.setAttribute("error", "Too many failed sign-in attempts. Please wait a few minutes and try again.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        try (Connection conn = DBConnection.getConnection()) {
            PreparedStatement pst = conn.prepareStatement(
                    "SELECT id, full_name, email, password, role, profile_image, is_banned FROM users WHERE email = ?");
            pst.setString(1, email.trim());
            ResultSet rs = pst.executeQuery();

            if (rs.next()) {
                String storedPassword = rs.getString("password");
                if (PasswordUtil.verify(password, storedPassword)) {
                    if (rs.getInt("is_banned") == 1) {
                        request.setAttribute("error", "Your account has been banned. Please contact the administrator.");
                        request.getRequestDispatcher("login.jsp").forward(request, response);
                        return;
                    }

                    RateLimitUtil.reset(rateKey);
                    int userId = rs.getInt("id");
                    if (PasswordUtil.needsUpgrade(storedPassword)) {
                        try (PreparedStatement upg = conn.prepareStatement("UPDATE users SET password = ? WHERE id = ?")) {
                            upg.setString(1, PasswordUtil.hash(password));
                            upg.setInt(2, userId);
                            upg.executeUpdate();
                        }
                    }

                    HttpSession existing = request.getSession(false);
                    if (existing != null) {
                        existing.invalidate();
                    }
                    HttpSession session = request.getSession(true);
                    session.setAttribute("userId", userId);
                    session.setAttribute("userName", rs.getString("full_name"));
                    session.setAttribute("userEmail", rs.getString("email"));
                    session.setAttribute("userRole", rs.getString("role"));
                    session.setAttribute("profileImage", rs.getString("profile_image"));
                    CsrfUtil.getToken(session);

                    if ("admin".equals(rs.getString("role"))) {
                        response.sendRedirect(request.getContextPath() + "/admin-dashboard.jsp");
                    } else {
                        response.sendRedirect(request.getContextPath() + "/user-dashboard.jsp");
                    }
                    return;
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("error", "Unable to sign in right now. Please try again.");
            request.getRequestDispatcher("login.jsp").forward(request, response);
            return;
        }

        RateLimitUtil.recordFailure(rateKey, WINDOW_MS);
        request.setAttribute("error", "Invalid email or password.");
        request.getRequestDispatcher("login.jsp").forward(request, response);
    }
}
