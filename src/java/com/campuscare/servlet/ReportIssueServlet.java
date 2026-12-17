package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import com.campuscare.util.CsrfUtil;
import com.campuscare.util.ImageValidationUtil;
import com.campuscare.util.UploadUtil;
import java.io.File;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;
import javax.servlet.ServletException;
import javax.servlet.annotation.MultipartConfig;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import javax.servlet.http.Part;

@WebServlet("/ReportIssueServlet")
@MultipartConfig(maxFileSize = 10485760, maxRequestSize = 12582912, fileSizeThreshold = 1048576)
public class ReportIssueServlet extends HttpServlet {

    private static final Set<String> ALLOWED_CATEGORIES = new HashSet<>(Arrays.asList(
            "IT & Network", "Electrical", "Plumbing", "Infrastructure", "Cleanliness", "Other"
    ));

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        if (!CsrfUtil.isValid(request)) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN, "Invalid or missing CSRF token.");
            return;
        }

        int userId = (Integer) session.getAttribute("userId");
        String title = request.getParameter("title");
        String category = request.getParameter("category");
        String description = request.getParameter("description");
        String location = request.getParameter("location");

        if (title == null || title.trim().isEmpty()
                || category == null || category.trim().isEmpty()
                || location == null || location.trim().isEmpty()) {
            request.setAttribute("error", "Title, category and location are required.");
            request.getRequestDispatcher("report-issue.jsp").forward(request, response);
            return;
        }

        String trimmedCat = category.trim();
        if (!ALLOWED_CATEGORIES.contains(trimmedCat)) {
            request.setAttribute("error", "Please select a valid complaint category.");
            request.getRequestDispatcher("report-issue.jsp").forward(request, response);
            return;
        }

        String trimmedTitle = title.trim();
        String trimmedLocation = location.trim();
        if (trimmedTitle.length() > 255 || trimmedLocation.length() > 255) {
            request.setAttribute("error", "Title and location must be 255 characters or fewer.");
            request.getRequestDispatcher("report-issue.jsp").forward(request, response);
            return;
        }

        String imagePath = null;
        Part filePart = request.getPart("image");
        if (filePart != null && filePart.getSize() > 0) {
            String submitted = filePart.getSubmittedFileName();
            if (submitted != null && !submitted.trim().isEmpty()) {
                String ext = ImageValidationUtil.extractSafeImageExtension(filePart);
                if (ext == null) {
                    request.setAttribute("error", "Only valid JPG and PNG image files are allowed.");
                    request.getRequestDispatcher("report-issue.jsp").forward(request, response);
                    return;
                }
                imagePath = "issue_" + UUID.randomUUID().toString().replace("-", "") + ext;
                File uploadDir = UploadUtil.getUploadDirectory(getServletContext());
                filePart.write(new File(uploadDir, imagePath).getAbsolutePath());
            }
        }

        String descValue = (description != null && !description.trim().isEmpty()) ? description.trim() : null;

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement banCheck = conn.prepareStatement("SELECT is_banned FROM users WHERE id = ?")) {
                banCheck.setInt(1, userId);
                ResultSet brs = banCheck.executeQuery();
                if (brs.next() && brs.getInt("is_banned") == 1) {
                    session.invalidate();
                    request.setAttribute("error", "Your account has been banned. Please contact the administrator.");
                    request.getRequestDispatcher("login.jsp").forward(request, response);
                    return;
                }
            }

            PreparedStatement pst = conn.prepareStatement(
                    "INSERT INTO issues (user_id, title, category, description, location, image_path) VALUES (?, ?, ?, ?, ?, ?)");
            pst.setInt(1, userId);
            pst.setString(2, trimmedTitle);
            pst.setString(3, trimmedCat);
            pst.setString(4, descValue);
            pst.setString(5, trimmedLocation);
            pst.setString(6, imagePath);
            pst.executeUpdate();
            session.setAttribute("successMsg", "Your request was submitted successfully.");
            response.sendRedirect(request.getContextPath() + "/my-complaints.jsp");
        } catch (Exception e) {
            e.printStackTrace();
            request.setAttribute("error", "Failed to submit request. Please try again.");
            request.getRequestDispatcher("report-issue.jsp").forward(request, response);
        }
    }
}
