import js from '@eslint/js';
import prettier from 'eslint-config-prettier';
import jsxA11y from 'eslint-plugin-jsx-a11y';
import reactHooks from 'eslint-plugin-react-hooks';
import reactRefresh from 'eslint-plugin-react-refresh';
import globals from 'globals';
import tseslint from 'typescript-eslint';

// FSD layers, top to bottom. A slice may import only from layers below it, and only through their public index.
const LAYERS = ['app', 'pages', 'widgets', 'features', 'entities', 'shared'];
const below = (layer) => LAYERS.slice(LAYERS.indexOf(layer) + 1);

export default tseslint.config(
  { ignores: ['dist', 'coverage', 'node_modules', '.scratch', 'ios/build'] },
  js.configs.recommended,
  ...tseslint.configs.strict,
  jsxA11y.flatConfigs.recommended,
  {
    files: ['**/*.{ts,tsx}'],
    languageOptions: { ecmaVersion: 2022, globals: { ...globals.browser, ...globals.node } },
    plugins: { 'react-hooks': reactHooks, 'react-refresh': reactRefresh },
    rules: {
      ...reactHooks.configs.recommended.rules,
      'react-refresh/only-export-components': ['warn', { allowConstantExport: true }],
      '@typescript-eslint/no-non-null-assertion': 'error',
      '@typescript-eslint/consistent-type-imports': 'error',
      'no-restricted-imports': [
        'error',
        {
          patterns: [
            {
              group: ['@/*/*/**', '!@/shared/ui/*', '!@/shared/lib/*'],
              message: 'Import a slice through its public index (FSD): @/layer/slice, not its internals.',
            },
            { group: ['../../*/**'], message: 'Use the @/ alias to reach another slice.' },
          ],
        },
      ],
    },
  },
  // Layer direction: each layer may not import the layers above it.
  ...LAYERS.slice(1).map((layer) => ({
    files: [`src/${layer}/**/*.{ts,tsx}`],
    rules: {
      'no-restricted-imports': [
        'error',
        {
          patterns: [
            {
              group: LAYERS.filter((l) => l !== layer && !below(layer).includes(l))
                .map((l) => `@/${l}/**`)
                .concat(LAYERS.filter((l) => l !== layer && !below(layer).includes(l)).map((l) => `@/${l}`)),
              message: below(layer).length
                ? `FSD: ${layer} may import only from ${below(layer).join(', ')}.`
                : 'FSD: shared is the bottom layer and may not import any other layer.',
            },
            {
              group: ['@/*/*/**', '!@/shared/ui/*', '!@/shared/lib/*'],
              message: 'Import a slice through its public index (FSD): @/layer/slice, not its internals.',
            },
          ],
        },
      ],
    },
  })),
  {
    files: ['**/*.{js,mjs}'],
    languageOptions: { ecmaVersion: 2022, sourceType: 'module', globals: globals.node },
  },
  {
    files: ['**/*.test.{ts,tsx}', 'src/shared/lib/testing/**'],
    rules: { '@typescript-eslint/no-non-null-assertion': 'off' },
  },
  {
    files: ['src/shared/ui/quest-icons/**', 'src/pages/icons-gallery/**', 'src/app/icons-gallery.tsx'],
    rules: { 'react-refresh/only-export-components': 'off' },
  },
  prettier,
);
