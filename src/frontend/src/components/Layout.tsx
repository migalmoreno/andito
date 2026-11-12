import { useMutation } from "@tanstack/react-query";
import { Navbar } from "./Navbar";
import { MobileMenu, Sidebar } from "./Sidebar";
import { useEffect } from "react";
import { LoadingBarContainer } from "react-top-loading-bar";
import { toast, Toaster } from "sonner";
import { apiUrl, galleryDlConfig } from "~/config";

interface LayoutProps {
  children: React.ReactNode;
}

export const Layout = ({ children }: LayoutProps) => {
  const mutation = useMutation({
    mutationFn: (settings: Record<string, unknown>) => {
      return fetch(`${apiUrl()}/api/v1/config`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
        },
        body: JSON.stringify(settings),
      });
    },
    onError: (error) => {
      toast.error("Failed to load config", { description: error.message });
    },
  });

  useEffect(() => {
    const settings = galleryDlConfig();
    if (Object.keys(settings).length > 0) {
      mutation.mutate(settings);
    }
  }, []);

  return (
    <LoadingBarContainer>
      <Toaster
        visibleToasts={1}
        theme="dark"
        toastOptions={{ classNames: { error: "!bg-red-900" } }}
      />
      <div className="flex flex-col h-full overflow-x-clip">
        <Navbar />
        <div className="flex flex-auto bg-black">
          <Sidebar />
          <MobileMenu />
          <div className="flex flex-auto items-center justify-center">
            {children}
          </div>
        </div>
      </div>
    </LoadingBarContainer>
  );
};
