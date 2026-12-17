package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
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

@WebServlet("/AdminUserStatusServlet")
public class AdminUserStatusServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null || !"admin".equals(session.getAttribute("userRole"))) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String userIdStr = request.getParameter("userId");
        String action = request.getParameter("action");

        if (userIdStr == null || (!"ban".equals(action) && !"unban".equals(action))) {
            session.setAttribute("errorMsg", "Invalid request parameters.");
            response.sendRedirect(request.getContextPath() + "/admin-users.jsp");
            return;
        }

        int userId;
        try {
            userId = Integer.parseInt(userIdStr.trim());
        } catch (NumberFormatException e) {
            session.setAttribute("errorMsg", "Invalid user ID.");
            response.sendRedirect(request.getContextPath() + "/admin-users.jsp");
            return;
        }

        int isBanned = "ban".equals(action) ? 1 : 0;

        try (Connection conn = DBConnection.getConnection()) {
            PreparedStatement check = conn.prepareStatement("SELECT role FROM users WHERE id = ?");
            check.setInt(1, userId);
            ResultSet rs = check.executeQuery();
            if (!rs.next()) {
                session.setAttribute("errorMsg", "User not found.");
                response.sendRedirect(request.getContextPath() + "/admin-users.jsp");
                return;
            }
            if ("admin".equals(rs.getString("role"))) {
                session.setAttribute("errorMsg", "Cannot ban administrator accounts.");
                response.sendRedirect(request.getContextPath() + "/admin-users.jsp");
                return;
            }

            PreparedStatement pst = conn.prepareStatement("UPDATE users SET is_banned = ? WHERE id = ? AND role = 'user'");
            pst.setInt(1, isBanned);
            pst.setInt(2, userId);
            pst.executeUpdate();

            session.setAttribute("successMsg", "User status updated successfully.");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMsg", "Unable to update user status right now.");
        }

        response.sendRedirect(request.getContextPath() + "/admin-users.jsp");
    }
}
