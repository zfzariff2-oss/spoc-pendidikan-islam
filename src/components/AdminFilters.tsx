/** Penapis seragam Tingkatan + Kelas untuk halaman admin/guru. */
import {
  CLASS_OPTIONS,
  FORM_OPTIONS,
  classesForForm,
  normalizeClassName,
  type FormLevel,
} from "@/lib/classes";
import { SelectInput } from "./ui";

export default function AdminFilters({
  form,
  className,
  onFormChange,
  onClassNameChange,
  allowedClasses,
  summary,
}: {
  form: FormLevel | "";
  className: string;
  onFormChange: (value: FormLevel | "") => void;
  onClassNameChange: (value: string) => void;
  /** Untuk guru: hadkan senarai kepada kelas yang ditetapkan. */
  allowedClasses?: string[] | null;
  summary?: string;
}) {
  const normalizedAllowed = (
    allowedClasses && allowedClasses.length > 0 ? allowedClasses : [...CLASS_OPTIONS]
  )
    .map((value) => normalizeClassName(value))
    .filter(Boolean);

  const formOptions = FORM_OPTIONS.filter((option) =>
    normalizedAllowed.some((value) => value.startsWith(`${option.value} `)),
  );

  const classOptions = form
    ? classesForForm(form).filter((value) => normalizedAllowed.includes(value))
    : normalizedAllowed;

  function changeForm(value: FormLevel | "") {
    onFormChange(value);
    if (value && className && !normalizeClassName(className).startsWith(`${value} `)) {
      onClassNameChange("");
    }
  }

  const active = Boolean(form || className);

  return (
    <div className="mt-5 rounded-2xl border border-slate-200 bg-white/80 p-4 shadow-sm">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-end">
        <div className="min-w-0 flex-1">
          <label
            htmlFor="adminFilterForm"
            className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400"
          >
            Tingkatan
          </label>
          <SelectInput
            id="adminFilterForm"
            value={form}
            onChange={(event) => changeForm(event.target.value as FormLevel | "")}
            className="mt-1 !py-2 text-sm"
          >
            <option value="">Semua Tingkatan</option>
            {formOptions.map((option) => (
              <option key={option.value} value={option.value}>
                {option.label}
              </option>
            ))}
          </SelectInput>
        </div>

        <div className="min-w-0 flex-1">
          <label
            htmlFor="adminFilterClass"
            className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400"
          >
            Kelas
          </label>
          <SelectInput
            id="adminFilterClass"
            value={className}
            onChange={(event) => onClassNameChange(event.target.value)}
            className="mt-1 !py-2 text-sm"
          >
            <option value="">Semua Kelas</option>
            {form ? (
              classOptions.map((value) => (
                <option key={value} value={value}>
                  {value}
                </option>
              ))
            ) : (
              <>
                <optgroup label="Tingkatan 1">
                  {classOptions
                    .filter((value) => value.startsWith("1 "))
                    .map((value) => (
                      <option key={value} value={value}>
                        {value}
                      </option>
                    ))}
                </optgroup>
                <optgroup label="Tingkatan 2">
                  {classOptions
                    .filter((value) => value.startsWith("2 "))
                    .map((value) => (
                      <option key={value} value={value}>
                        {value}
                      </option>
                    ))}
                </optgroup>
              </>
            )}
          </SelectInput>
        </div>

        <button
          type="button"
          onClick={() => {
            onFormChange("");
            onClassNameChange("");
          }}
          disabled={!active}
          className="transition-soft rounded-full border-2 border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-500 hover:border-forest/30 hover:text-forest disabled:cursor-not-allowed disabled:opacity-40"
        >
          Set semula
        </button>
      </div>
      {summary && <p className="mt-3 text-xs font-medium text-slate-400">{summary}</p>}
    </div>
  );
}
