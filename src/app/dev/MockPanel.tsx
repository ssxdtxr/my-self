import { useState } from 'react';
import {
  mockConfigToSearch,
  OPERATIONS,
  parseMockConfig,
  resetMockStorage,
  SCENARIO_LABELS,
  SCENARIOS,
  type MockConfig,
  type Operation,
  type Scenario,
} from '@/shared/api';

/**
 * Dev-only switch for the mock server: scenario, latency, failing calls. Applies by reloading
 * with the new query string, so the current state is always shareable as a link.
 */
export function MockPanel() {
  const [open, setOpen] = useState(false);
  const [config, setConfig] = useState<MockConfig>(() => parseMockConfig(window.location.search));

  const apply = (next: MockConfig) => {
    window.location.search = mockConfigToSearch(next);
  };
  const toggleFail = (op: Operation) => {
    const fail = new Set(config.fail);
    if (fail.has(op)) fail.delete(op);
    else fail.add(op);
    setConfig({ ...config, fail });
  };

  return (
    <div className="fixed right-3 bottom-3 z-50 text-xs">
      {open ? (
        <form
          className="glass w-72 space-y-3 rounded-2xl p-4"
          aria-label="Настройки мокового сервера"
          onSubmit={(e) => {
            e.preventDefault();
            apply(config);
          }}
        >
          <label className="block">
            <span className="font-semibold">Сценарий</span>
            <select
              className="mt-1 w-full rounded-lg border border-black/10 bg-white p-1.5"
              value={config.scenario}
              onChange={(e) => {
                const scenario = SCENARIOS.find((s) => s === e.target.value);
                if (scenario) setConfig({ ...config, scenario: scenario satisfies Scenario });
              }}
            >
              {SCENARIOS.map((s) => (
                <option key={s} value={s}>
                  {SCENARIO_LABELS[s]}
                </option>
              ))}
            </select>
          </label>
          <label className="block">
            <span className="font-semibold">Задержка: {config.latency} мс</span>
            <input
              className="mt-1 w-full"
              type="range"
              min={0}
              max={3000}
              step={50}
              value={config.latency}
              onChange={(e) => setConfig({ ...config, latency: Number(e.target.value) })}
            />
          </label>
          <fieldset>
            <legend className="font-semibold">Падают вызовы</legend>
            <div className="mt-1 grid grid-cols-2 gap-1">
              {OPERATIONS.map((op) => (
                <label key={op} className="flex items-center gap-1.5">
                  <input type="checkbox" checked={config.fail.has(op)} onChange={() => toggleFail(op)} />
                  <code>{op}</code>
                </label>
              ))}
            </div>
          </fieldset>
          <div className="flex gap-2">
            <button type="submit" className="flex-1 rounded-lg bg-ink px-3 py-2 font-semibold text-white">
              Применить
            </button>
            <button
              type="button"
              className="rounded-lg border border-black/10 px-3 py-2"
              onClick={() => {
                resetMockStorage();
                apply(config);
              }}
            >
              Сбросить данные
            </button>
            <button type="button" className="rounded-lg px-2" aria-label="Закрыть" onClick={() => setOpen(false)}>
              ×
            </button>
          </div>
        </form>
      ) : (
        <button type="button" className="glass rounded-full px-3 py-2 font-semibold" onClick={() => setOpen(true)}>
          Mock · {config.scenario}
          {config.fail.size ? ` · ✕${config.fail.size}` : ''}
        </button>
      )}
    </div>
  );
}
