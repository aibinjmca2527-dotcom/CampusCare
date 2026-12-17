package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import com.campuscare.util.MailConfig;
import com.campuscare.util.PasswordUtil;
import com.campuscare.util.RateLimitUtil;
import com.campuscare.util.SimpleSmtpMail;
import java.io.IOException;
import java.security.SecureRandom;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

@WebServlet("/ForgotPasswordServlet")
public class ForgotPasswordServlet extends HttpServlet {

    private static final String UPPER = "ABCDEFGHJKLMNPQRSTUVWXYZ";
    private static final String LOWER = "abcdefghijkmnpqrstuvwxyz";
    private static final String DIGITS = "23456789";
    private static final String ALL_CHARS = UPPER + LOWER + DIGITS;
    private static final int MAX_RESETS_PER_WINDOW = 5;
    private static final long WINDOW_MS = 10 * 60 * 1000L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String email = request.getParameter("email");
        if (email == null || email.trim().isEmpty()) {
            request.setAttribute("error", "Please enter your registered email address.");
            request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
            return;
        }

        String rateKey = "forgot:" + RateLimitUtil.clientIp(request);
        if (!RateLimitUtil.isAllowed(rateKey, MAX_RESETS_PER_WINDOW, WINDOW_MS)) {
            request.setAttribute("error", "Too many password reset requests. Please wait a few minutes and try again.");
            request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
            return;
        }

        MailConfig mailConfig = MailConfig.load(getServletContext());
        if (!mailConfig.isEnabled()) {
            request.setAttribute("error", "Password reset email is not configured yet. Please contact the system administrator.");
            request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
            return;
        }

        try (Connection conn = DBConnection.getConnection()) {
            PreparedStatement find = conn.prepareStatement(
                    "SELECT id, full_name, role, is_banned FROM users WHERE email = ?");
            find.setString(1, email.trim());
            ResultSet rs = find.executeQuery();

            if (!rs.next()) {
                request.setAttribute("success",
                        "If that email is registered, a temporary password has been sent.");
                request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
                return;
            }

            if (rs.getInt("is_banned") == 1) {
                request.setAttribute("error", "Your account has been banned. You cannot reset your password.");
                request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
                return;
            }

            if ("admin".equals(rs.getString("role"))) {
                request.setAttribute("error", "Admin password reset is not available here. Contact system admin.");
                request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
                return;
            }

            String newPassword = generatePassword(10);
            String hashedPassword = PasswordUtil.hash(newPassword);
            String name = rs.getString("full_name");

            conn.setAutoCommit(false);
            try (PreparedStatement update = conn.prepareStatement("UPDATE users SET password = ? WHERE email = ?")) {
                update.setString(1, hashedPassword);
                update.setString(2, email.trim());
                update.executeUpdate();

                String body = "Hello " + name + ",\n\n"
                        + "Your CampusCare password has been reset.\n\n"
                        + "Temporary password: " + newPassword + "\n\n"
                        + "Please sign in and change your password from your Profile Settings page.\n\n"
                        + "— CampusCare";

                SimpleSmtpMail.send(mailConfig, email.trim(),
                        "CampusCare – Your Temporary Password", body);

                conn.commit();
            } catch (Exception mailEx) {
                conn.rollback();
                throw mailEx;
            }

            request.getSession().setAttribute("successMsg",
                    "A temporary password has been sent to your email. Please sign in.");
            response.sendRedirect(request.getContextPath() + "/login.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("error", "Unable to send password reset email right now. Please verify email configuration or try again.");
            request.getRequestDispatcher("forgot-password.jsp").forward(request, response);
        }
    }

    private String generatePassword(int length) {
        SecureRandom random = new SecureRandom();
        char[] pwd = new char[Math.max(length, 6)];
        pwd[0] = UPPER.charAt(random.nextInt(UPPER.length()));
        pwd[1] = LOWER.charAt(random.nextInt(LOWER.length()));
        pwd[2] = DIGITS.charAt(random.nextInt(DIGITS.length()));
        for (int i = 3; i < pwd.length; i++) {
            pwd[i] = ALL_CHARS.charAt(random.nextInt(ALL_CHARS.length()));
        }
        for (int i = pwd.length - 1; i > 0; i--) {
            int j = random.nextInt(i + 1);
            char tmp = pwd[i];
            pwd[i] = pwd[j];
            pwd[j] = tmp;
        }
        return new String(pwd);
    }
}
