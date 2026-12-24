const apps = ['Instagram', 'TikTok', 'YouTube'];

class PreviewDay {
  constructor() {
    this.number = 0;
    this.selected = new Set(apps.slice(0, 2));
    this.reset();
  }

  reset() {
    this.number++;
    this.read = 0;
    this.usage = new Map();
    this.released = false;
  }

  get used() {
    return [...this.usage.values()].reduce((total, value) => total + value, 0);
  }

  get due() { return this.used >= 60 && !this.released; }
  get eligible() { return this.read >= 30; }
  get locked() { return this.used > 0 || this.released; }

  toggle(name) {
    if (this.locked || !apps.includes(name)) return;
    if (!this.selected.delete(name)) this.selected.add(name);
  }

  use(name, seconds) {
    if (this.due || !this.selected.has(name) || seconds <= 0) return;
    this.usage.set(name, (this.usage.get(name) || 0) + seconds);
    if (this.eligible && this.used >= 60) this.released = true;
  }

  advance(seconds) {
    if (seconds <= 0) return;
    this.read = Math.min(60, this.read + seconds);
    if (this.read === 60) this.released = true;
  }

  end() {
    if (this.due && this.eligible) this.released = true;
  }
}

if (typeof module !== 'undefined') module.exports = PreviewDay;
