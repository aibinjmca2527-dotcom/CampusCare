package com.campuscare.util;

import java.io.IOException;
import java.io.InputStream;
import javax.servlet.http.Part;

/**
 * Validates uploaded image extensions and magic-byte signatures (JPEG/PNG).
 */
public final class ImageValidationUtil {

    private ImageValidationUtil() {
    }

    public static String extractSafeImageExtension(Part part) throws IOException {
        if (part == null || part.getSize() <= 0) {
            return null;
        }
        String submitted = part.getSubmittedFileName();
        if (submitted == null || submitted.trim().isEmpty()) {
            return null;
        }
        int dot = submitted.lastIndexOf('.');
        if (dot < 0) {
            return null;
        }
        String ext = submitted.substring(dot).toLowerCase();
        if (!".jpg".equals(ext) && !".jpeg".equals(ext) && !".png".equals(ext)) {
            return null;
        }
        if (!hasValidImageMagicBytes(part, ext)) {
            return null;
        }
        return ext;
    }

    private static boolean hasValidImageMagicBytes(Part part, String ext) throws IOException {
        byte[] header = new byte[8];
        try (InputStream in = part.getInputStream()) {
            int read = 0;
            while (read < header.length) {
                int r = in.read(header, read, header.length - read);
                if (r == -1) break;
                read += r;
            }
            if (read < 4) {
                return false;
            }
        }
        if (".png".equals(ext)) {
            return (header[0] & 0xFF) == 0x89
                    && (header[1] & 0xFF) == 0x50
                    && (header[2] & 0xFF) == 0x4E
                    && (header[3] & 0xFF) == 0x47
                    && (header[4] & 0xFF) == 0x0D
                    && (header[5] & 0xFF) == 0x0A
                    && (header[6] & 0xFF) == 0x1A
                    && (header[7] & 0xFF) == 0x0A;
        }
        // JPEG: FF D8 FF
        return (header[0] & 0xFF) == 0xFF
                && (header[1] & 0xFF) == 0xD8
                && (header[2] & 0xFF) == 0xFF;
    }
}
