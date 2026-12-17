package com.campuscare.servlet;

import com.campuscare.db.DBConnection;
import com.campuscare.util.CsrfUtil;
import com.campuscare.util.ImageValidationUtil;
import com.campuscare.util.PasswordUtil;
import com.campuscare.util.UploadUtil;
import java.io.File;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.UUID;
import javax.servlet.ServletException;
import javax.servlet.annotation.MultipartConfig;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;
import javax.servlet.http.Part;

@WebServlet("/UpdateProfileServlet")
@MultipartConfig(maxFileSize = 5242880, maxRequestSize = 6291456, fileSizeThreshold = 1048576)
public class UpdateProfileServlet extends HttpServlet {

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

        boolean isAdmin = "admin".equals(session.getAttribute("userRole"));
        String redirectPage = isAdmin ? "/admin-profile.jsp" : "/profile.jsp";

        int userId = (Integer) session.getAttribute("userId");
        String fullName = request.getParameter("fullName");
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");

        if (fullName == null || fullName.trim().isEmpty() || !fullName.trim().matches("^[a-zA-Z\\s]{2,50}$")) {
            session.setAttribute("profileError", "Full name must contain only letters and spaces (2–50 characters).");
            response.sendRedirect(request.getContextPath() + redirectPage);
            return;
        }

        if (newPassword != null && !newPassword.isEmpty()) {
            if (!PasswordUtil.isStrong(newPassword)) {
                session.setAttribute("profileError",
                        "Password must be 6–128 characters and include at least one uppercase letter and one digit.");
                response.sendRedirect(request.getContextPath() + redirectPage);
                return;
            }
            if (!newPassword.equals(confirmPassword)) {
                session.setAttribute("profileError", "Passwords do not match.");
                response.sendRedirect(request.getContextPath() + redirectPage);
                return;
            }
        }

        String profileImage = (String) session.getAttribute("profileImage");
        Part photoPart = request.getPart("profilePhoto");
        if (photoPart != null && photoPart.getSize() > 0) {
            String submitted = photoPart.getSubmittedFileName();
            if (submitted != null && !submitted.trim().isEmpty()) {
                String ext = ImageValidationUtil.extractSafeImageExtension(photoPart);
                if (ext == null) {
                    session.setAttribute("profileError", "Profile photo must be a valid JPG or PNG image.");
                    response.sendRedirect(request.getContextPath() + redirectPage);
                    return;
                }
                profileImage = "profile_" + UUID.randomUUID().toString().replace("-", "") + ext;
                File uploadDir = UploadUtil.getUploadDirectory(getServletContext());
                photoPart.write(new File(uploadDir, profileImage).getAbsolutePath());
            }
        }

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement banCheck = conn.prepareStatement("SELECT is_banned FROM users WHERE id = ?")) {
                banCheck.setInt(1, userId);
                ResultSet brs = banCheck.executeQuery();
                if (brs.next() && brs.getInt("is_banned") == 1) {
                    session.invalidate();
                    response.sendRedirect(request.getContextPath() + "/login.jsp");
                    return;
                }
            }

            String sql;
            if (newPassword != null && !newPassword.isEmpty()) {
                sql = "UPDATE users SET full_name = ?, password = ?, profile_image = ? WHERE id = ?";
            } else {
                sql = "UPDATE users SET full_name = ?, profile_image = ? WHERE id = ?";
            }

            PreparedStatement pst = conn.prepareStatement(sql);
            pst.setString(1, fullName.trim());
            if (newPassword != null && !newPassword.isEmpty()) {
                pst.setString(2, PasswordUtil.hash(newPassword));
                pst.setString(3, profileImage);
                pst.setInt(4, userId);
            } else {
                pst.setString(2, profileImage);
                pst.setInt(3, userId);
            }
            pst.executeUpdate();

            session.setAttribute("userName", fullName.trim());
            session.setAttribute("profileImage", profileImage);
            session.setAttribute("profileSuccess", "Profile updated successfully.");
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("profileError", "Unable to update profile right now.");
        }

        response.sendRedirect(request.getContextPath() + redirectPage);
    }
}
