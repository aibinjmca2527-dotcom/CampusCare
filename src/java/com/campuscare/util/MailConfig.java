package com.campuscare.util;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;
import javax.servlet.ServletContext;

public final class MailConfig {

    private final boolean enabled;
    private final String host;
    private final int port;
    private final String username;
    private final String password;
    private final String from;
    private final boolean startTls;

    private MailConfig(boolean enabled, String host, int port, String username,
                       String password, String from, boolean startTls) {
        this.enabled = enabled;
        this.host = host;
        this.port = port;
        this.username = username;
        this.password = password;
        this.from = from;
        this.startTls = startTls;
    }

    public static MailConfig load(ServletContext context) {
        Properties props = new Properties();
        InputStream in = null;
        try {
            if (context != null) {
                String path = context.getRealPath("/WEB-INF/email.properties");
                if (path != null) {
                    File file = new File(path);
                    if (file.isFile()) {
                        in = new FileInputStream(file);
                        props.load(in);
                    }
                }
                if (props.isEmpty()) {
                    in = context.getResourceAsStream("/WEB-INF/email.properties");
                    if (in != null) {
                        props.load(in);
                    }
                }
            }
        } catch (IOException ignored) {
        } finally {
            if (in != null) {
                try {
                    in.close();
                } catch (IOException ignored) {
                }
            }
        }

        boolean enabled = Boolean.parseBoolean(resolve(props, "mail.enabled", "MAIL_ENABLED", "false"));
        String host = resolve(props, "mail.smtp.host", "MAIL_SMTP_HOST", "smtp.gmail.com");
        int port = parseIntSafe(resolve(props, "mail.smtp.port", "MAIL_SMTP_PORT", "587"), 587);
        String username = resolve(props, "mail.smtp.username", "MAIL_SMTP_USERNAME", "");
        String password = resolve(props, "mail.smtp.password", "MAIL_SMTP_PASSWORD", "");
        if (host.toLowerCase().contains("gmail.com")) {
            password = password.replaceAll("\\s+", "");
        }
        String from = resolve(props, "mail.from", "MAIL_FROM", username);
        boolean startTls = Boolean.parseBoolean(resolve(props, "mail.smtp.starttls", "MAIL_SMTP_STARTTLS", "true"));

        return new MailConfig(enabled, host, port, username, password, from, startTls);
    }

    private static String resolve(Properties props, String propKey, String envKey, String fallback) {
        String envVal = System.getenv(envKey);
        if (envVal != null && !envVal.trim().isEmpty()) {
            return envVal.trim();
        }
        String propVal = props.getProperty(propKey);
        if (propVal != null && !propVal.trim().isEmpty()) {
            return propVal.trim();
        }
        return fallback;
    }

    private static int parseIntSafe(String val, int fallback) {
        try {
            return Integer.parseInt(val);
        } catch (NumberFormatException e) {
            return fallback;
        }
    }

    public boolean isEnabled() {
        return enabled
                && host != null && !host.isEmpty()
                && username != null && !username.isEmpty() && !"your_email@gmail.com".equalsIgnoreCase(username)
                && password != null && !password.isEmpty() && !"your_app_password_here".equals(password)
                && from != null && !from.isEmpty();
    }

    public String getHost() { return host; }
    public int getPort() { return port; }
    public String getUsername() { return username; }
    public String getPassword() { return password; }
    public String getFrom() { return from; }
    public boolean isStartTls() { return startTls; }
}
