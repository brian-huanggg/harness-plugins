import { formatDay } from "./dates";
import type { Order } from "./orders";

export function orderCreated(order: Order) {
  return { type: "order.created", id: order.id, total: order.total, day: formatDay(order.createdAt) };
}
