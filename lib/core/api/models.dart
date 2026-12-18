String _asString(Object? value) {
  if (value is String) return value;
  return value == null ? '' : value.toString();
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _asInt(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

/// A company served by the API (ASKU, Girum Hospital, …).
class CompanyInfo {
  const CompanyInfo({required this.id, required this.title});

  final String id;
  final String title;

  factory CompanyInfo.fromJson(Map<String, dynamic> json) => CompanyInfo(
    id: _asString(json['id']).trim(),
    title: _asString(json['title']).trim(),
  );
}

/// The signed-in identity returned by the backend.
class SessionUser {
  const SessionUser({
    required this.token,
    required this.identity,
    this.company = 'ASKU',
  });

  final String token;
  final String identity;

  /// Company title selected at login, for example `ASKU`.
  final String company;

  /// `EXAMPLE\jdoe` becomes `jdoe`.
  String get displayName {
    final slash = identity.indexOf(r'\');
    final value = slash >= 0 ? identity.substring(slash + 1) : identity;
    return value.isEmpty ? identity : value;
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'[._\s@]+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }
}

class OrderLine {
  const OrderLine({
    required this.itemNo,
    required this.description,
    required this.quantity,
    required this.unitOfMeasure,
    required this.locationCode,
    required this.currentInventory,
    required this.currentUnitCost,
    required this.previousUnitCost,
    required this.amountIncludingVat,
  });

  final String itemNo;
  final String description;
  final double quantity;
  final String unitOfMeasure;
  final String locationCode;
  final double currentInventory;
  final double currentUnitCost;
  final double previousUnitCost;
  final double amountIncludingVat;

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    itemNo: _asString(json['item_no']),
    description: _asString(json['description']),
    quantity: _asDouble(json['quantity']),
    unitOfMeasure: _asString(json['unit_of_measure']).trim(),
    locationCode: _asString(json['location_code']).trim(),
    currentInventory: _asDouble(json['current_inventory']),
    currentUnitCost: _asDouble(json['current_unit_cost']),
    previousUnitCost: _asDouble(json['previous_unit_cost']),
    amountIncludingVat: _asDouble(json['amount_including_vat']),
  );
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.orderNo,
    required this.vendor,
    required this.postingDate,
    required this.totalAmount,
    required this.lineCount,
    required this.items,
  });

  final String orderNo;
  final String vendor;
  final DateTime? postingDate;
  final double totalAmount;
  final int lineCount;
  final List<OrderLine> items;

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return PurchaseOrder(
      orderNo: _asString(json['order_no']),
      vendor: _asString(json['vendor']),
      postingDate: DateTime.tryParse(_asString(json['posting_date'])),
      totalAmount: _asDouble(json['total_amount']),
      lineCount: _asInt(json['line_count']),
      items: rawItems is List
          ? [
              for (final item in rawItems)
                if (item is Map)
                  OrderLine.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
    );
  }
}

class ApprovalResult {
  const ApprovalResult({
    required this.orderNo,
    required this.success,
    required this.message,
  });
  final String orderNo;
  final bool success;
  final String message;

  factory ApprovalResult.fromJson(Map<String, dynamic> json) {
    final result = json['result'];
    final map = result is Map
        ? Map<String, dynamic>.from(result)
        : const <String, dynamic>{};
    return ApprovalResult(
      orderNo: _asString(json['order_no']),
      success: map['success'] == true,
      message: _asString(map['message']),
    );
  }
}

/// One step in an order's approval workflow.
class ApprovalStep {
  const ApprovalStep({
    required this.sequenceNo,
    required this.approverId,
    required this.status,
  });

  final int sequenceNo;
  final String approverId;
  final String status;

  factory ApprovalStep.fromJson(Map<String, dynamic> json) => ApprovalStep(
    sequenceNo: _asInt(json['sequence_no']),
    approverId: _asString(json['approver_id']).trim(),
    status: _asString(json['status']).trim(),
  );
}

/// The approval workflow of one order, as reported by NAV.
///
/// The list grows or shrinks with the workflow, so callers must not assume a
/// fixed number of steps.
class ApprovalHistory {
  const ApprovalHistory({
    required this.orderNo,
    required this.senderId,
    required this.steps,
  });

  final String orderNo;
  final String senderId;
  final List<ApprovalStep> steps;

  /// `ABG\sender user` becomes `sender user`.
  String get senderName {
    final slash = senderId.indexOf(r'\');
    final value = slash >= 0 ? senderId.substring(slash + 1) : senderId;
    return value.isEmpty ? senderId : value;
  }

  factory ApprovalHistory.fromJson(Map<String, dynamic> json) {
    final raw = json['approval_history'];
    return ApprovalHistory(
      orderNo: _asString(json['order_no']),
      senderId: _asString(json['sender_id']).trim(),
      steps: raw is List
          ? [
              for (final step in raw)
                if (step is Map)
                  ApprovalStep.fromJson(Map<String, dynamic>.from(step)),
            ]
          : const [],
    );
  }
}

/// The last posted purchase of one order line item, as reported by NAV.
class PreviousPurchase {
  const PreviousPurchase({
    required this.vendor,
    required this.item,
    required this.postingDate,
    required this.quantity,
    required this.totalPrice,
  });

  final String vendor;
  final String item;
  final DateTime? postingDate;
  final double quantity;
  final double totalPrice;

  factory PreviousPurchase.fromJson(Map<String, dynamic> json) =>
      PreviousPurchase(
        vendor: _asString(json['vendor']).trim(),
        item: _asString(json['item']).trim(),
        postingDate: DateTime.tryParse(_asString(json['posting_date'])),
        quantity: _asDouble(json['quantity']),
        totalPrice: _asDouble(json['total_price']),
      );
}

/// The last purchase history of one item line; [previousPurchase] is null when
/// the item has never been purchased before.
class ItemPurchaseHistory {
  const ItemPurchaseHistory({
    required this.orderNo,
    required this.lineIndex,
    required this.previousPurchase,
  });

  final String orderNo;
  final int lineIndex;
  final PreviousPurchase? previousPurchase;

  factory ItemPurchaseHistory.fromJson(Map<String, dynamic> json) {
    final raw = json['previous_purchase'];
    return ItemPurchaseHistory(
      orderNo: _asString(json['order_no']),
      lineIndex: _asInt(json['line_index']),
      previousPurchase: raw is Map
          ? PreviousPurchase.fromJson(Map<String, dynamic>.from(raw))
          : null,
    );
  }
}

/// One released order in the released list.
///
/// [approvedOn] is the latest approval round's time in UTC; display code
/// converts it to Addis Ababa time.
class ReleasedOrderSummary {
  const ReleasedOrderSummary({
    required this.orderNo,
    required this.vendor,
    required this.approvedOn,
    required this.totalAmount,
  });

  final String orderNo;
  final String vendor;
  final DateTime? approvedOn;
  final double totalAmount;

  factory ReleasedOrderSummary.fromJson(Map<String, dynamic> json) =>
      ReleasedOrderSummary(
        orderNo: _asString(json['order_no']).trim(),
        vendor: _asString(json['vendor']).trim(),
        approvedOn: DateTime.tryParse(_asString(json['approved_on'])),
        totalAmount: _asDouble(json['total_amount']),
      );
}

/// One approver in a released order's latest approval round.
class ReleasedApproval {
  const ReleasedApproval({
    required this.sequence,
    required this.approver,
    required this.status,
    required this.approvedOn,
  });

  final int sequence;
  final String approver;
  final String status;

  /// Approval time in UTC, or null when NAV did not report one.
  final DateTime? approvedOn;

  factory ReleasedApproval.fromJson(Map<String, dynamic> json) =>
      ReleasedApproval(
        sequence: _asInt(json['sequence']),
        approver: _asString(json['approver']).trim(),
        status: _asString(json['status']).trim(),
        approvedOn: DateTime.tryParse(_asString(json['approved_on'])),
      );
}

/// One item line of a released order.
class ReleasedOrderLine {
  const ReleasedOrderLine({
    required this.lineNo,
    required this.type,
    required this.itemNo,
    required this.description,
    required this.unitOfMeasure,
    required this.locationCode,
    required this.quantity,
    required this.quantityReceived,
    required this.quantityInvoiced,
    required this.quantityRemaining,
    required this.unitCost,
    required this.amountIncludingVat,
    required this.invoiceStatus,
  });

  final int lineNo;
  final String type;
  final String itemNo;
  final String description;
  final String unitOfMeasure;
  final String locationCode;
  final double quantity;
  final double quantityReceived;
  final double quantityInvoiced;
  final double quantityRemaining;
  final double unitCost;
  final double amountIncludingVat;
  final String invoiceStatus;

  factory ReleasedOrderLine.fromJson(Map<String, dynamic> json) =>
      ReleasedOrderLine(
        lineNo: _asInt(json['line_no']),
        type: _asString(json['type']).trim(),
        itemNo: _asString(json['item_no']).trim(),
        description: _asString(json['description']),
        unitOfMeasure: _asString(json['unit_of_measure']).trim(),
        locationCode: _asString(json['location_code']).trim(),
        quantity: _asDouble(json['quantity']),
        quantityReceived: _asDouble(json['quantity_received']),
        quantityInvoiced: _asDouble(json['quantity_invoiced']),
        quantityRemaining: _asDouble(json['quantity_remaining']),
        unitCost: _asDouble(json['unit_cost']),
        amountIncludingVat: _asDouble(json['amount_including_vat']),
        invoiceStatus: _asString(json['invoice_status']).trim(),
      );
}

/// A released Purchase Order with its approval chain and item lines.
class ReleasedOrder {
  const ReleasedOrder({
    required this.orderNo,
    required this.vendor,
    required this.postingDate,
    required this.status,
    required this.approvedOn,
    required this.totalAmount,
    required this.linesTotal,
    required this.approvals,
    required this.lines,
  });

  final String orderNo;
  final String vendor;
  final DateTime? postingDate;
  final String status;

  /// Latest approval round's completion time in UTC.
  final DateTime? approvedOn;
  final double totalAmount;
  final int linesTotal;
  final List<ReleasedApproval> approvals;
  final List<ReleasedOrderLine> lines;

  factory ReleasedOrder.fromJson(Map<String, dynamic> json) {
    final rawApprovals = json['approvals'];
    final rawLines = json['lines'];
    return ReleasedOrder(
      orderNo: _asString(json['order_no']).trim(),
      vendor: _asString(json['vendor']).trim(),
      postingDate: DateTime.tryParse(_asString(json['posting_date'])),
      status: _asString(json['status']).trim(),
      approvedOn: DateTime.tryParse(_asString(json['approved_on'])),
      totalAmount: _asDouble(json['total_amount']),
      linesTotal: _asInt(json['lines_total']),
      approvals: rawApprovals is List
          ? [
              for (final approval in rawApprovals)
                if (approval is Map)
                  ReleasedApproval.fromJson(
                    Map<String, dynamic>.from(approval),
                  ),
            ]
          : const [],
      lines: rawLines is List
          ? [
              for (final line in rawLines)
                if (line is Map)
                  ReleasedOrderLine.fromJson(Map<String, dynamic>.from(line)),
            ]
          : const [],
    );
  }
}
