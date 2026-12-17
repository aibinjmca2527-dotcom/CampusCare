package com.campuscare.util;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.concurrent.ConcurrentHashMap;
import javax.servlet.http.HttpServletRequest;

/**
 * Lightweight in-memory sliding-window rate limiter to protect authentication
 * and password reset endpoints from brute-force and abuse.
 */
public final class RateLimitUtil {

    private static final ConcurrentHashMap<String, Deque<Long>> BUCKETS = new ConcurrentHashMap<>();
    private static final int MAX_ENTRIES = 5000;

    private RateLimitUtil() {
    }

    public static String clientIp(HttpServletRequest request) {
        String ip = request.getRemoteAddr();
        return ip != null ? ip : "unknown";
    }

    public static boolean isAllowed(String key, int maxRequests, long windowMillis) {
        long now = System.currentTimeMillis();
        if (BUCKETS.size() > MAX_ENTRIES) {
            BUCKETS.clear();
        }
        Deque<Long> timestamps = BUCKETS.computeIfAbsent(key, k -> new ArrayDeque<>());
        synchronized (timestamps) {
            while (!timestamps.isEmpty() && (now - timestamps.peekFirst()) > windowMillis) {
                timestamps.pollFirst();
            }
            if (timestamps.size() >= maxRequests) {
                return false;
            }
            timestamps.addLast(now);
            return true;
        }
    }

    public static void recordFailure(String key, long windowMillis) {
        long now = System.currentTimeMillis();
        if (BUCKETS.size() > MAX_ENTRIES) {
            BUCKETS.clear();
        }
        Deque<Long> timestamps = BUCKETS.computeIfAbsent(key, k -> new ArrayDeque<>());
        synchronized (timestamps) {
            while (!timestamps.isEmpty() && (now - timestamps.peekFirst()) > windowMillis) {
                timestamps.pollFirst();
            }
            timestamps.addLast(now);
        }
    }

    public static boolean isBlocked(String key, int maxFailures, long windowMillis) {
        Deque<Long> timestamps = BUCKETS.get(key);
        if (timestamps == null) {
            return false;
        }
        long now = System.currentTimeMillis();
        synchronized (timestamps) {
            while (!timestamps.isEmpty() && (now - timestamps.peekFirst()) > windowMillis) {
                timestamps.pollFirst();
            }
            return timestamps.size() >= maxFailures;
        }
    }

    public static void reset(String key) {
        BUCKETS.remove(key);
    }
}
