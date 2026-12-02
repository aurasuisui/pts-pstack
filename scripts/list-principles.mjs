#!/usr/bin/env node
/**
 * list-principles.mjs — 把 SKILL.md §二 的映射表读出来。
 *
 * 映射表只有一个真相：SKILL.md 里那张表。本脚本不存第二份名单，改了表这里随之改变。
 *
 *   node scripts/list-principles.mjs          按型列出「必读 / 可选」
 *   node scripts/list-principles.mjs --check  校验表里点到的原则文件都存在
 *
 * 退出码：0 正常；1 解析失败或 --check 有缺失；2 用法错误。
 */
import { existsSync, readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const root = join(dirname(fileURLToPath(import.meta.url)), '..')
const SKILL = join(root, 'SKILL.md')
const PRINCIPLES = join(root, 'principles')
const NAME = /^[a-z0-9]+(?:-[a-z0-9]+)+$/u
const SEPARATORS = /[+,、，]/u
const RULE_ROW = /^:?-{3,}:?$/u

/** 把一格拆成名表；「—」等占位符不产生名字。 */
function names(cell) {
  return cell.split(SEPARATORS).map((part) => part.trim()).filter((part) => NAME.test(part))
}

/** 表头靠内容认，不靠位置：含「必读」的那一行是表头。 */
function isHeader(cells) {
  return cells[0] === '型' || cells.some((cell) => cell.includes('必读'))
}

/** 取出「## 二、…」到下一个二级标题之间的表格行。 */
function mapping(text) {
  const at = text.indexOf('## 二、')
  if (at < 0) throw new Error('SKILL.md 里找不到「## 二、」这一节')
  const rest = text.slice(at + 1)
  const stop = rest.indexOf('\n## ')
  const section = stop < 0 ? rest : rest.slice(0, stop)
  const rows = []
  const unparsed = []
  for (const line of section.split(/\r?\n/u)) {
    if (!line.startsWith('|')) continue
    const cells = line.split('|').slice(1, -1).map((cell) => cell.trim())
    if (cells.length < 3 || cells.every((cell) => RULE_ROW.test(cell))) continue
    const lists = cells.slice(1).map(names)
    if (lists.some((list) => list.length > 0)) {
      rows.push({ type: cells[0], required: lists[0] ?? [], optional: lists[1] ?? [] })
    } else if (!isHeader(cells)) {
      unparsed.push(line)
    }
  }
  if (rows.length === 0) throw new Error('「二、原则接线」里没有解析到表格行')
  return { rows, unparsed }
}

function list(rows) {
  for (const row of rows) {
    console.log(row.type)
    console.log('  必读: ' + (row.required.join(' + ') || '—'))
    console.log('  可选: ' + (row.optional.join(', ') || '—'))
  }
  const total = new Set(rows.flatMap((row) => [...row.required, ...row.optional])).size
  console.log('')
  console.log('源: SKILL.md §二 —— ' + rows.length + ' 型 / ' + total + ' 条原则')
}

function check(rows, unparsed) {
  const wanted = [...new Set(rows.flatMap((row) => [...row.required, ...row.optional]))]
  const missing = wanted.filter((name) => !existsSync(join(PRINCIPLES, name + '.md')))
  for (const name of missing) console.log('MISSING ' + name + ' -> principles/' + name + '.md')
  if (missing.length > 0) {
    console.log('FAIL: ' + missing.length + '/' + wanted.length + ' 条原则文件缺失')
    return 1
  }
  if (unparsed.length > 0) {
    console.log('FAIL: ' + unparsed.length + ' 行表格没有被解析，校验不完整')
    return 1
  }
  console.log('OK: ' + wanted.length + '/' + wanted.length + ' 条原则文件存在')
  return 0
}

const mode = process.argv[2]
try {
  const { rows, unparsed } = mapping(readFileSync(SKILL, 'utf8'))
  for (const line of unparsed) console.error('WARN 无法解析的表格行: ' + line)
  if (mode === undefined) {
    list(rows)
  } else if (mode === '--check') {
    process.exitCode = check(rows, unparsed)
  } else {
    console.error('用法: node scripts/list-principles.mjs [--check]')
    process.exitCode = 2
  }
} catch (error) {
  console.error('FAIL: ' + (error instanceof Error ? error.message : String(error)))
  process.exitCode = 1
}
