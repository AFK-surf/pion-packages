import { readFileSync } from "node:fs";

const [operation, source] = process.argv.slice(2);
const text = readFileSync(source, "utf8");
if (operation === "lower") {
  process.stdout.write(text.toLowerCase() + "\n");
} else {
  const output = text.split("\n").map(
    (row) => row.trim() + "\n" + row.trimStart() + "\n" + row.trimEnd() + "\n",
  ).join("");
  process.stdout.write(output + "\n");
}
