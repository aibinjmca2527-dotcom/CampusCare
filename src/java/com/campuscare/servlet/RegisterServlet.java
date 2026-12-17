package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import com.campuscare.util.PasswordUtil;
import com.campuscare.util.RateLimitUtil;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;

@WebServlet("/RegisterServlet")
public class RegisterServlet extends HttpServlet {

    private static final int MAX_REGISTRATIONS = 10;
    private static final long WINDOW_MS = 10 * 60 * 1000L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String rateKey = "register:" + RateLimitUtil.clientIp(request);
        if (!RateLimitUtil.isAllowed(rateKey, MAX_REGISTRATIONS, WINDOW_MS)) {
            request.setAttribute("error", "Too many registration attempts. Please wait a few minutes and try again.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        String fullName = request.getParameter("fullName");
        String email = request.getParameter("email");
        String phone = request.getParameter("phone");
        String department = request.getParameter("department");
        String password = request.getParameter("password");

        if (fullName == null || fullName.trim().isEmpty()
                || email == null || email.trim().isEmpty()
                || department == null || department.trim().isEmpty()
                || password == null || password.isEmpty()) {
            request.setAttribute("error", "Please fill all required fields.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        if (!fullName.trim().matches("^[a-zA-Z\\s]{2,50}$")) {
            request.setAttribute("error", "Full Name must contain only letters and spaces (2–50 characters).");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        String trimmedEmail = email.trim();
        if (!trimmedEmail.matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$") || trimmedEmail.length() > 150) {
            request.setAttribute("error", "Please enter a valid email address.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        String cleanDepartment = department.trim().replaceAll("[\\p{Cntrl}]", "");
        if (cleanDepartment.isEmpty() || cleanDepartment.length() > 100) {
            request.setAttribute("error", "Please select a valid department.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        String normalizedPhone = null;
        if (phone != null && !phone.trim().isEmpty()) {
            String compact = phone.trim().replaceAll("[\\s-]+", "");
            if (!compact.matches("^\\+?[0-9]{10,15}$")) {
                request.setAttribute("error", "Phone number must be 10–15 digits with optional leading '+'.");
                request.getRequestDispatcher("register.jsp").forward(request, response);
                return;
            }
            normalizedPhone = phone.trim();
        }

        if (!PasswordUtil.isStrong(password)) {
            request.setAttribute("error",
                    "Password must be 6–128 characters and include at least one uppercase letter and one digit.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
            return;
        }

        try (Connection conn = DBConnection.getConnection()) {
            PreparedStatement check = conn.prepareStatement("SELECT id FROM users WHERE email = ?");
            check.setString(1, trimmedEmail);
            if (check.executeQuery().next()) {
                request.setAttribute("error", "An account with this email already exists.");
                request.getRequestDispatcher("register.jsp").forward(request, response);
                return;
            }

            PreparedStatement insert = conn.prepareStatement(
                    "INSERT INTO users (full_name, email, password, phone, role, department) VALUES (?, ?, ?, ?, 'user', ?)");
            insert.setString(1, fullName.trim());
            insert.setString(2, trimmedEmail);
            insert.setString(3, PasswordUtil.hash(password));
            insert.setString(4, normalizedPhone);
            insert.setString(5, cleanDepartment);
            insert.executeUpdate();

            request.getSession().setAttribute("successMsg", "Account created. Please sign in.");
            request.getSession().setAttribute("justRegistered", true);
            response.sendRedirect(request.getContextPath() + "/login.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("error", "Registration failed. Please try again.");
            request.getRequestDispatcher("register.jsp").forward(request, response);
        }
    }
}
