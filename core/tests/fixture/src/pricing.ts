export type Discount = { code: string; percent: number };

export function calculateTotal(subtotal: number, discounts: Discount[]): number {
  let total = subtotal;
  for (const d of discounts) {
    total = Math.round(total * (1 - d.percent / 100));
  }
  return total;
}
