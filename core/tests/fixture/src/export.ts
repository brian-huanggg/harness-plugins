import { formatDay } from "./dates";
import { loadOrders } from "./orders";

export async function exportOrders(customerId: string): Promise<string> {
  const orders = await loadOrders(customerId);
  return orders.map((o) => `${o.id},${formatDay(o.createdAt)},${o.total}`).join("\n");
}
