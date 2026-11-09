package com.wallet.common.exception;

import lombok.Getter;
import org.springframework.http.HttpStatus;

@Getter
public enum ErrorCode {

    // General & Infrastructure (SDD §6)
    INTERNAL_SERVER_ERROR(HttpStatus.INTERNAL_SERVER_ERROR, "Đã có lỗi hệ thống xảy ra, vui lòng thử lại sau"),
    VALIDATION_ERROR(HttpStatus.BAD_REQUEST, "Dữ liệu yêu cầu không hợp lệ"),
    BAD_REQUEST(HttpStatus.BAD_REQUEST, "Yêu cầu không hợp lệ"),
    SESSION_EXPIRED(HttpStatus.UNAUTHORIZED, "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại"),
    UNAUTHORIZED(HttpStatus.UNAUTHORIZED, "Chưa xác thực danh tính"),
    FORBIDDEN(HttpStatus.FORBIDDEN, "Bạn không có quyền thực hiện thao tác này"),
    NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy tài nguyên yêu cầu"),
    RATE_LIMITED(HttpStatus.TOO_MANY_REQUESTS, "Bạn thao tác quá nhanh, vui lòng thử lại sau"),
    UPSTREAM_TIMEOUT(HttpStatus.GATEWAY_TIMEOUT, "Kết nối dịch vụ đối tác quá hạn thời gian"),

    // Idempotency (QT-GD-01.5)
    IDEMPOTENCY_CONFLICT(HttpStatus.CONFLICT, "Khóa yêu cầu (Idempotency Key) bị xung đột nội dung"),
    IDEMPOTENCY_IN_PROGRESS(HttpStatus.CONFLICT, "Giao dịch đang được xử lý, vui lòng không gửi lặp"),

    // Step-up & Authentication (SYS-01, ACC-01..06)
    STEP_UP_REQUIRED(HttpStatus.FORBIDDEN, "Yêu cầu xác thực bảo mật bước hai"),
    AUTH_TOKEN_INVALID(HttpStatus.FORBIDDEN, "Mã xác thực bảo mật không hợp lệ hoặc đã hết hạn"),
    AUTH_TOKEN_USED(HttpStatus.FORBIDDEN, "Mã xác thực bảo mật đã được sử dụng"),
    OTP_EXPIRED(HttpStatus.UNPROCESSABLE_ENTITY, "Mã OTP đã hết hạn, vui lòng yêu cầu mã mới"),
    OTP_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Mã OTP không chính xác"),
    CHALLENGE_LOCKED(HttpStatus.LOCKED, "Đã vượt quá số lần thử, vui lòng đợi mở khóa"),
    OTP_RESEND_TOO_SOON(HttpStatus.TOO_MANY_REQUESTS, "Vui lòng đợi trước khi gửi lại OTP"),
    BIOMETRIC_FAILED(HttpStatus.UNPROCESSABLE_ENTITY, "Xác thực sinh trắc học không thành công"),
    AUTH_METHOD_UNAVAILABLE(HttpStatus.UNPROCESSABLE_ENTITY, "Phương thức xác thực không khả dụng"),
    INVALID_CREDENTIALS(HttpStatus.UNAUTHORIZED, "Thông tin đăng nhập không chính xác"),
    LOGIN_TEMP_LOCKED(HttpStatus.LOCKED, "Tài khoản bị tạm khóa do nhập sai nhiều lần"),
    ACCOUNT_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy tài khoản người dùng"),
    USER_ALREADY_EXISTS(HttpStatus.CONFLICT, "Tài khoản người dùng đã tồn tại"),
    PHONE_ALREADY_EXISTS(HttpStatus.CONFLICT, "Số điện thoại này đã được đăng ký tài khoản"),
    EMAIL_ALREADY_EXISTS(HttpStatus.CONFLICT, "Email này đã được sử dụng"),
    INVALID_CURRENT_PASSWORD(HttpStatus.BAD_REQUEST, "Mật khẩu hiện tại không chính xác"),
    PIN_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Mã PIN không chính xác"),
    REGISTRATION_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy yêu cầu đăng ký"),
    REGISTRATION_EXPIRED(HttpStatus.GONE, "Yêu cầu đăng ký đã hết hạn"),

    // eKYC (SYS-02)
    EKYC_REQUIRED(HttpStatus.FORBIDDEN, "Tài khoản cần hoàn thành định danh eKYC trước khi sử dụng"),
    EKYC_REJECTED(HttpStatus.UNPROCESSABLE_ENTITY, "Hồ sơ eKYC bị từ chối"),
    EKYC_IMAGE_QUALITY(HttpStatus.UNPROCESSABLE_ENTITY, "Ảnh giấy tờ tùy thân không rõ nét"),

    // Wallet, Ledger & Limits (QT-GD-01, BR-07..BR-11)
    WALLET_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy ví thanh toán"),
    WALLET_INACTIVE(HttpStatus.UNPROCESSABLE_ENTITY, "Ví đang bị khóa hoặc không hoạt động"),
    INSUFFICIENT_BALANCE(HttpStatus.UNPROCESSABLE_ENTITY, "Số dư khả dụng không đủ để thực hiện giao dịch"),
    AMOUNT_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền giao dịch không hợp lệ"),
    RECEIVER_NOT_FOUND(HttpStatus.NOT_FOUND, "Người nhận tiền không tồn tại trong hệ thống"),
    RECEIVER_IS_SELF(HttpStatus.UNPROCESSABLE_ENTITY, "Không thể tự chuyển tiền cho chính mình"),
    LIMIT_PER_TXN_EXCEEDED(HttpStatus.UNPROCESSABLE_ENTITY, "Vượt quá hạn mức tối đa cho một giao dịch"),
    LIMIT_DAILY_EXCEEDED(HttpStatus.UNPROCESSABLE_ENTITY, "Vượt quá hạn mức giao dịch trong ngày"),
    LIMIT_MONTHLY_EXCEEDED(HttpStatus.UNPROCESSABLE_ENTITY, "Vượt quá hạn mức giao dịch trong tháng"),
    TXN_PENDING(HttpStatus.CONFLICT, "Đang có giao dịch khác chờ xử lý, vui lòng hoàn tất trước"),
    TXN_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy thông tin giao dịch"),

    // Bank Integration (ACC-07, ACC-08)
    BANK_UNSUPPORTED(HttpStatus.UNPROCESSABLE_ENTITY, "Ngân hàng chưa được hỗ trợ liên kết"),
    BANK_LINK_ALREADY_EXISTS(HttpStatus.CONFLICT, "Tài khoản ngân hàng này đã được liên kết"),
    BANK_LINK_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy liên kết ngân hàng"),
    BANK_LINK_HAS_PENDING_TXN(HttpStatus.CONFLICT, "Không thể hủy liên kết khi còn giao dịch đang chờ xử lý"),

    // Savings (SAV-01..04)
    SAVINGS_PRODUCT_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy gói tiết kiệm kỳ hạn"),
    SAVINGS_DEPOSIT_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy sổ tiết kiệm"),
    SAVINGS_AMOUNT_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền gửi hoặc rút không hợp lệ"),
    MIN_DEPOSIT_AMOUNT_NOT_MET(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền gửi tối thiểu là 100.000 VND"),
    DEPOSIT_NOT_ACTIVE(HttpStatus.UNPROCESSABLE_ENTITY, "Sổ tiết kiệm không ở trạng thái hoạt động"),
    TAILOC_SUSPENDED(HttpStatus.UNPROCESSABLE_ENTITY, "Ví Tài Lộc đang bị tạm khóa"),
    EARLY_WITHDRAW_NOT_ALLOWED(HttpStatus.UNPROCESSABLE_ENTITY, "Gói tiết kiệm không cho phép rút trước hạn"),
    WITHDRAW_EXCEEDS_BALANCE(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền rút vượt quá số dư khả dụng"),

    // Group Fund (GRP-01..06, BR-21..23)
    GROUP_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy quỹ nhóm"),
    GROUP_PERMISSION_DENIED(HttpStatus.FORBIDDEN, "Chỉ trưởng nhóm mới có quyền thực hiện thao tác này"),
    GROUP_BALANCE_NOT_ZERO(HttpStatus.UNPROCESSABLE_ENTITY, "Số dư quỹ nhóm phải bằng 0 trước khi giải tán"),
    FUND_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy quỹ nhóm"),
    NOT_FUND_LEADER(HttpStatus.FORBIDDEN, "Chỉ trưởng nhóm mới có quyền thực hiện thao tác này"),
    NOT_FUND_MEMBER(HttpStatus.FORBIDDEN, "Bạn không phải là thành viên của quỹ nhóm này"),
    FUND_MEMBER_LIMIT_EXCEEDED(HttpStatus.UNPROCESSABLE_ENTITY, "Quỹ nhóm đã đạt số lượng thành viên tối đa (50 thành viên)"),
    FUND_ALREADY_MEMBER(HttpStatus.CONFLICT, "Người dùng đã là thành viên của quỹ nhóm"),
    FUND_INVITATION_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy lời mời tham gia quỹ"),
    FUND_INVITATION_EXPIRED(HttpStatus.UNPROCESSABLE_ENTITY, "Lời mời tham gia quỹ đã hết hạn"),
    FUND_INVITATION_NOT_PENDING(HttpStatus.UNPROCESSABLE_ENTITY, "Lời mời không ở trạng thái chờ phản hồi"),
    FUND_BALANCE_NOT_ZERO(HttpStatus.UNPROCESSABLE_ENTITY, "Quỹ vẫn còn số dư, không thể giải tán quỹ. Vui lòng rút hết số dư về ví chính trước."),
    FUND_HAS_PENDING_TXN(HttpStatus.UNPROCESSABLE_ENTITY, "Quỹ đang có giao dịch chờ xử lý, không thể giải tán"),
    CANNOT_LEAVE_AS_LEADER(HttpStatus.UNPROCESSABLE_ENTITY, "Trưởng nhóm không thể tự rời quỹ. Hãy giải tán quỹ hoặc bàn giao quyền."),
    CANNOT_REMOVE_LEADER(HttpStatus.UNPROCESSABLE_ENTITY, "Không thể xóa trưởng nhóm khỏi quỹ"),
    FUND_CLOSED(HttpStatus.UNPROCESSABLE_ENTITY, "Quỹ nhóm đã giải tán hoặc không còn hoạt động"),
    FUND_WITHDRAW_RULE_VIOLATION(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền rút vượt quá hạn mức rút tối đa mỗi lần của quỹ"),
    FUND_MIN_CONTRIBUTION_VIOLATION(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền đóng góp nhỏ hơn mức đóng góp tối thiểu quy định của quỹ"),
    FUND_NAME_ALREADY_EXISTS(HttpStatus.CONFLICT, "Tên quỹ nhóm đã tồn tại, vui lòng chọn tên khác"),

    // BNPL (BNPL-01..05)
    BNPL_ALREADY_REGISTERED(HttpStatus.CONFLICT, "Bạn đã đăng ký hồ sơ Ví trả sau"),
    BNPL_PROFILE_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy hồ sơ Ví trả sau"),
    BNPL_NOT_ACTIVE(HttpStatus.FORBIDDEN, "Ví trả sau không ở trạng thái hoạt động"),
    BNPL_PENDING_REVIEW(HttpStatus.FORBIDDEN, "Hồ sơ Ví trả sau đang trong quá trình xét duyệt"),
    BNPL_RESTRICTED_OVERDUE(HttpStatus.FORBIDDEN, "Ví trả sau bị tạm khóa do có khoản nợ quá hạn"),
    BNPL_LIMIT_INSUFFICIENT(HttpStatus.UNPROCESSABLE_ENTITY, "Hạn mức khả dụng Ví trả sau không đủ để thanh toán"),
    BNPL_SERVICE_UNSUPPORTED(HttpStatus.UNPROCESSABLE_ENTITY, "Dịch vụ không hỗ trợ thanh toán qua Ví trả sau"),
    BNPL_QUOTE_EXPIRED(HttpStatus.UNPROCESSABLE_ENTITY, "Báo giá thanh toán nợ đã hết hạn"),
    BNPL_QUOTE_CONSUMED(HttpStatus.UNPROCESSABLE_ENTITY, "Báo giá thanh toán nợ đã được sử dụng"),
    BNPL_AMOUNT_CHANGED(HttpStatus.CONFLICT, "Dư nợ đã thay đổi so với báo giá ban đầu, vui lòng xác nhận lại"),
    BNPL_NO_DEBT(HttpStatus.UNPROCESSABLE_ENTITY, "Không có dư nợ cần thanh toán"),
    BNPL_PARTIAL_NOT_ALLOWED_AFTER_DUE(HttpStatus.UNPROCESSABLE_ENTITY, "Không cho phép thanh toán một phần khi đang có khoản nợ quá hạn"),
    BNPL_SOURCE_NOT_OWNED(HttpStatus.FORBIDDEN, "Nguồn tiền thanh toán nợ không thuộc sở hữu của bạn"),

    // Expense & Spending Limits (EXP-01..04)
    CATEGORY_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Danh mục chi tiêu không hợp lệ"),
    TXN_NOT_CATEGORIZABLE(HttpStatus.UNPROCESSABLE_ENTITY, "Giao dịch không hợp lệ để phân loại"),
    DATE_RANGE_INVALID(HttpStatus.BAD_REQUEST, "Khoảng thời gian thống kê không hợp lệ"),
    LIMIT_AMOUNT_INVALID(HttpStatus.UNPROCESSABLE_ENTITY, "Số tiền hạn mức không hợp lệ"),
    LIMIT_BELOW_SPENT(HttpStatus.CONFLICT, "Hạn mức mới nhỏ hơn số tiền đã chi tiêu trong kỳ"),
    SPENDING_LIMIT_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy hạn mức chi tiêu"),

    // Notification & Automation (Module 10)
    NOTIFICATION_NOT_FOUND(HttpStatus.NOT_FOUND, "Không tìm thấy thông báo");

    private final HttpStatus httpStatus;
    private final String defaultMessage;

    ErrorCode(HttpStatus httpStatus, String defaultMessage) {
        this.httpStatus = httpStatus;
        this.defaultMessage = defaultMessage;
    }
}

