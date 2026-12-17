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

@WebServlet("/SubmitRatingServlet")
public class SubmitRatingServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        String issueIdStr = request.getParameter("issueId");
        String ratingStr = request.getParameter("rating");
        String feedback = request.getParameter("feedback");
        String redirect = request.getParameter("redirect");
        String targetPage = "dashboard".equals(redirect) ? "/user-dashboard.jsp" : "/my-complaints.jsp";

        if (issueIdStr == null || ratingStr == null) {
            session.setAttribute("errorMsg", "Please select a rating before submitting.");
            response.sendRedirect(request.getContextPath() + targetPage);
            return;
        }

        try {
            int issueId = Integer.parseInt(issueIdStr.trim());
            int rating = Integer.parseInt(ratingStr.trim());
            if (rating < 1 || rating > 5) {
                session.setAttribute("errorMsg", "Rating must be between 1 and 5 stars.");
                response.sendRedirect(request.getContextPath() + targetPage);
                return;
            }

            try (Connection conn = DBConnection.getConnection()) {
                PreparedStatement pst = conn.prepareStatement(
                        "UPDATE issues SET user_rating = ?, user_feedback = ? WHERE id = ? AND user_id = ? AND status = 'Resolved'");
                pst.setInt(1, rating);
                pst.setString(2, feedback != null ? feedback.trim() : "");
                pst.setInt(3, issueId);
                pst.setInt(4, userId);

                int updated = pst.executeUpdate();
                if (updated > 0) {
                    session.setAttribute("successMsg", "Thank you for your feedback!");
                } else {
                    session.setAttribute("errorMsg", "Failed to submit rating. The issue might not be resolved yet.");
                }
            }
        } catch (NumberFormatException e) {
            session.setAttribute("errorMsg", "Invalid rating values submitted.");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("errorMsg", "Unable to save your feedback right now.");
        }

        response.sendRedirect(request.getContextPath() + targetPage);
    }
}
