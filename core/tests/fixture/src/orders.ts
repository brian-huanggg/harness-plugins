export type Order = { id: string; customerId: string; total: number; createdAt: Date };

const orders: Order[] = [];

export async function loadOrders(customerId: string): Promise<Order[]> {
  return orders.filter((o) => o.customerId === customerId);
}
