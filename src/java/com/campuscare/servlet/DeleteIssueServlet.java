package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

@WebServlet("/DeleteIssueServlet")
public class DeleteIssueServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        String issueIdStr = request.getParameter("issueId");

        if (issueIdStr != null && !issueIdStr.trim().isEmpty()) {
            try {
                int issueId = Integer.parseInt(issueIdStr.trim());
                try (Connection conn = DBConnection.getConnection()) {
                    // Only the owner may withdraw their own Pending complaint
                    PreparedStatement pst = conn.prepareStatement(
                            "DELETE FROM issues WHERE id = ? AND user_id = ? AND status = 'Pending'");
                    pst.setInt(1, issueId);
                    pst.setInt(2, userId);

                    int deleted = pst.executeUpdate();
                    if (deleted > 0) {
                        session.setAttribute("successMsg", "Request deleted successfully.");
                    } else {
                        session.setAttribute("errorMsg", "Only pending requests owned by you can be deleted.");
                    }
                }
            } catch (NumberFormatException e) {
                session.setAttribute("errorMsg", "Invalid request identifier.");
            } catch (Exception e) {
                e.printStackTrace();
                session.setAttribute("errorMsg", "Unable to delete request right now.");
            }
        }

        response.sendRedirect(request.getContextPath() + "/my-complaints.jsp");
    }
}
