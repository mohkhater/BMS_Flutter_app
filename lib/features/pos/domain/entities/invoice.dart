import 'package:equatable/equatable.dart';
import 'cart_item.dart';

enum PaymentMethod { cash, card, credit }
enum SyncStatus { pending, synced, failed }

class Invoice extends Equatable {
  final String id;
  final List<CartItem> items;
  final double subTotal;
  final double discount;
  final double grandTotal;
  final PaymentMethod paymentMethod;
  final String cashierId;
  final String deviceId;
  final SyncStatus syncStatus;
  final DateTime createdAt;

  const Invoice({
    required this.id,
    required this.items,
    required this.subTotal,
    this.discount = 0.0,
    required this.grandTotal,
    required this.paymentMethod,
    required this.cashierId,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        items,
        subTotal,
        discount,
        grandTotal,
        paymentMethod,
        cashierId,
        deviceId,
        syncStatus,
        createdAt,
      ];
}