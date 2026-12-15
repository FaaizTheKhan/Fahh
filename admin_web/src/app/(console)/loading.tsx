export default function ConsoleLoading() {
  return (
    <div className="space-y-6" aria-busy="true" aria-label="Loading console data">
      <div className="flex items-end justify-between gap-4">
        <div className="space-y-2">
          <div className="skeleton h-2.5 w-24" />
          <div className="skeleton h-6 w-56" />
          <div className="skeleton h-3 w-80 max-w-full" />
        </div>
        <div className="skeleton h-10 w-28" />
      </div>
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {Array.from({ length: 4 }).map((_, index) => (
          <div key={index} className="panel h-[118px] p-5">
            <div className="skeleton h-2.5 w-24" />
            <div className="mt-4 skeleton h-7 w-32" />
            <div className="mt-3 skeleton h-2.5 w-40" />
          </div>
        ))}
      </div>
      <div className="panel h-[420px] p-5">
        <div className="skeleton h-3 w-40" />
        <div className="mt-5 space-y-3">
          {Array.from({ length: 8 }).map((_, index) => (
            <div key={index} className="skeleton h-11 w-full" />
          ))}
        </div>
      </div>
    </div>
  );
}
